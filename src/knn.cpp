#include "knn.hpp"
#include "distance.hpp"

#include <algorithm>
#include <array>
#include <exception>
#include <stdexcept>
#include <utility>

namespace {

constexpr std::size_t NUM_CLASSES = 10;

using Neighbor = std::pair<double, std::size_t>;

using DistanceFn = double (*)(const float*, const float*, std::size_t) noexcept;

void validateDataset(const Dataset& data) {
    const auto d = data.dimensions();

    if (d == 0 || data.size() == 0 || data.pixels.size() % d != 0 ||
        data.pixels.size() / d != data.size()) {

        throw std::invalid_argument("Invalid dataset shape");
    }

    for (auto label : data.labels) {
        if (label >= NUM_CLASSES) {
            throw std::invalid_argument("Invalid label");
        }
    }
}

std::uint8_t majorityVote(const Dataset& training, const std::vector<Neighbor>& heap) {
    std::array<std::size_t, NUM_CLASSES> votes{};

    for (const auto& neighbor : heap) {
        ++votes[training.labels[neighbor.second]];
    }

    // max_element returns the first maximum: ties favor the smallest label.
    return static_cast<std::uint8_t>(std::max_element(votes.begin(), votes.end()) - votes.begin());
}

#ifdef KNN_PRECOMPUTE_NORMS
std::vector<double> prepareTrainingNorms(const Dataset& training, DistanceMetric metric) {
    if (metric != DistanceMetric::Cosine) {
        return {};
    }
    std::vector<double> norms(training.size());
    for (std::size_t i = 0; i < training.size(); ++i) {
        norms[i] = l2Norm(training.image(i), training.dimensions());
    }
    return norms;
}

#endif

#ifndef KNN_BLOCKING
std::uint8_t predictOne(const Dataset& training,
                        const float* query,
                        std::size_t k,
                        DistanceFn distance
#ifdef KNN_PRECOMPUTE_NORMS
                        ,
                        const std::vector<double>& trainingNorms
#endif
#ifdef KNN_REUSE_HEAP
                        ,
                        std::vector<Neighbor>& heap
#endif
) {
#ifdef KNN_REUSE_HEAP
    // clear() preserves capacity; reserve() allocates only when capacity is insufficient.
    heap.clear();
#else
    std::vector<Neighbor> heap;
#endif
    heap.reserve(k);

    const auto d = training.dimensions();

#ifdef KNN_PRECOMPUTE_NORMS
    const bool cached = !trainingNorms.empty();
    const double queryNorm = cached ? l2Norm(query, d) : 0.0;
#endif

    // Find the k nearest neighbors
    for (std::size_t i = 0; i < training.size(); ++i) {

        // pair compares distance first, then training index for deterministic ties.
#ifdef KNN_PRECOMPUTE_NORMS
        const double value =
            cached
                ? cosineDistanceWithNorms(query, training.image(i), d, queryNorm, trainingNorms[i])
                : distance(query, training.image(i), d);
        const Neighbor candidate{value, i};
#else
        const Neighbor candidate{distance(query, training.image(i), d), i};
#endif

        if (heap.size() < k) {
            heap.push_back(candidate);

            std::push_heap(heap.begin(), heap.end());

        } else if (candidate < heap.front()) {

            std::pop_heap(heap.begin(), heap.end());

            heap.back() = candidate;

            std::push_heap(heap.begin(), heap.end());
        }
    }

    return majorityVote(training, heap);
}

#endif

#ifdef KNN_BLOCKING
#if !defined(KNN_PRECOMPUTE_NORMS) || !defined(KNN_REUSE_HEAP)
#error "Blocking requires cached norms and heap reuse"
#endif
#ifndef KNN_QUERY_BLOCK
#define KNN_QUERY_BLOCK 16
#endif
#ifndef KNN_TRAIN_BLOCK
#define KNN_TRAIN_BLOCK 256
#endif
static_assert(KNN_QUERY_BLOCK > 0 && KNN_TRAIN_BLOCK > 0);
constexpr std::size_t QUERY_BLOCK = KNN_QUERY_BLOCK;
constexpr std::size_t TRAIN_BLOCK = KNN_TRAIN_BLOCK;

struct QueryState {
    std::vector<Neighbor> heap;
    double norm = 0.0;
};

// One worker owns a batch of queries and its scratch space. Every heap survives
// all training tiles; the original training index remains the tie breaker.
void predictBlock(const Dataset& training,
                  const Dataset& testing,
                  std::size_t first,
                  std::size_t count,
                  std::size_t k,
                  DistanceFn distance,
                  const std::vector<double>& trainingNorms,
                  std::vector<QueryState>& scratch,
                  std::vector<std::uint8_t>& predictions) {
    const auto queries = std::min(QUERY_BLOCK, count - first);
    const auto d = training.dimensions();
    const bool cached = !trainingNorms.empty();
    // Never shrink scratch: preserve heap capacities across batches.
    if (scratch.size() < queries) {
        scratch.resize(queries);
    }
    for (std::size_t q = 0; q < queries; ++q) {
        auto& state = scratch[q];
        state.heap.clear();
        state.heap.reserve(k);
        state.norm = cached ? l2Norm(testing.image(first + q), d) : 0.0;
    }

    for (std::size_t begin = 0; begin < training.size();) {
        const auto end = begin + std::min(TRAIN_BLOCK, training.size() - begin);
        for (std::size_t q = 0; q < queries; ++q) {
            auto& state = scratch[q];
            auto& heap = state.heap;
            const auto* query = testing.image(first + q);
            for (std::size_t i = begin; i < end; ++i) {
                const double value =
                    cached ? cosineDistanceWithNorms(
                                 query, training.image(i), d, state.norm, trainingNorms[i])
                           : distance(query, training.image(i), d);
                const Neighbor candidate{value, i};
                if (heap.size() < k) {
                    heap.push_back(candidate);
                    std::push_heap(heap.begin(), heap.end());
                } else if (candidate < heap.front()) {
                    std::pop_heap(heap.begin(), heap.end());
                    heap.back() = candidate;
                    std::push_heap(heap.begin(), heap.end());
                }
            }
        }
        begin = end;
    }
    for (std::size_t q = 0; q < queries; ++q) {
        predictions[first + q] = majorityVote(training, scratch[q].heap);
    }
}
#endif

DistanceFn preparePrediction(const Dataset& training,
                             const Dataset& testing,
                             std::size_t k,
                             DistanceMetric metric,
                             std::size_t count) {
    validateDataset(training);
    validateDataset(testing);

    if (training.dimensions() != testing.dimensions()) {
        throw std::invalid_argument("Incompatible dimensions");
    }

    if (k == 0 || k > training.size()) {
        throw std::invalid_argument("Invalid k");
    }

    if (count == 0 || count > testing.size()) {
        throw std::invalid_argument("Invalid test count");
    }

    switch (metric) {
    case DistanceMetric::Euclidean:
        return euclideanSquared;

    case DistanceMetric::Cosine:
        return cosineDistance;

    default:
        throw std::invalid_argument("Unknown metric");
    }
}

} // namespace

std::vector<std::uint8_t> predictSequential(const Dataset& training,
                                            const Dataset& testing,
                                            std::size_t k,
                                            DistanceMetric metric,
                                            std::size_t count) {
    const auto distance = preparePrediction(training, testing, k, metric, count);
#ifdef KNN_PRECOMPUTE_NORMS
    const auto trainingNorms = prepareTrainingNorms(training, metric);
#endif

    std::vector<std::uint8_t> predictions(count);
#ifdef KNN_BLOCKING
    std::vector<QueryState> scratch;
    const auto batches = count / QUERY_BLOCK + (count % QUERY_BLOCK != 0);
    for (std::size_t batch = 0; batch < batches; ++batch) {
        predictBlock(training,
                     testing,
                     batch * QUERY_BLOCK,
                     count,
                     k,
                     distance,
                     trainingNorms,
                     scratch,
                     predictions);
    }
#else
#ifdef KNN_REUSE_HEAP
    std::vector<Neighbor> heap;
#endif

    for (std::size_t i = 0; i < count; ++i) {
        predictions[i] = predictOne(training,
                                    testing.image(i),
                                    k,
                                    distance
#ifdef KNN_PRECOMPUTE_NORMS
                                    ,
                                    trainingNorms
#endif
#ifdef KNN_REUSE_HEAP
                                    ,
                                    heap
#endif
        );
    }

#endif
    return predictions;
}

#ifdef _OPENMP

std::vector<std::uint8_t> predictParallel(const Dataset& training,
                                          const Dataset& testing,
                                          std::size_t k,
                                          DistanceMetric metric,
                                          std::size_t count) {
    const auto distance = preparePrediction(training, testing, k, metric, count);
#ifdef KNN_PRECOMPUTE_NORMS
    const auto trainingNorms = prepareTrainingNorms(training, metric);
#endif

    std::vector<std::uint8_t> predictions(count);
#ifdef KNN_BLOCKING
    std::vector<QueryState> scratch;
    const auto batches = count / QUERY_BLOCK + (count % QUERY_BLOCK != 0);
    std::exception_ptr failure;
#pragma omp parallel for default(none) shared(training,                                            \
                                                  testing,                                         \
                                                  k,                                               \
                                                  count,                                           \
                                                  distance,                                        \
                                                  trainingNorms,                                   \
                                                  predictions,                                     \
                                                  failure,                                         \
                                                  batches) private(scratch) schedule(runtime)
    for (std::size_t batch = 0; batch < batches; ++batch) {
        try {
            predictBlock(training,
                         testing,
                         batch * QUERY_BLOCK,
                         count,
                         k,
                         distance,
                         trainingNorms,
                         scratch,
                         predictions);
        } catch (...) {
#pragma omp critical(knn_prediction_error)
            {
                if (!failure) {
                    failure = std::current_exception();
                }
            }
        }
    }
#else
#ifdef KNN_REUSE_HEAP
    std::vector<Neighbor> heap;
#endif

    // Capture exceptions inside the OpenMP region and rethrow after the join.
    std::exception_ptr failure;

#if defined(KNN_PRECOMPUTE_NORMS) && defined(KNN_REUSE_HEAP)
#pragma omp parallel for default(none) shared(                                                     \
        training, testing, k, count, distance, predictions, failure, trainingNorms) private(heap)  \
    schedule(runtime)
#elif defined(KNN_PRECOMPUTE_NORMS)
#pragma omp parallel for default(none)                                                             \
    shared(training, testing, k, count, distance, predictions, failure, trainingNorms)             \
    schedule(runtime)
#elif defined(KNN_REUSE_HEAP)
#pragma omp parallel for default(none)                                                             \
    shared(training, testing, k, count, distance, predictions, failure) private(heap)              \
    schedule(runtime)
#else
#pragma omp parallel for default(none)                                                             \
    shared(training, testing, k, count, distance, predictions, failure) schedule(runtime)
#endif
    for (std::size_t i = 0; i < count; ++i) {
        try {
            predictions[i] = predictOne(training,
                                        testing.image(i),
                                        k,
                                        distance
#ifdef KNN_PRECOMPUTE_NORMS
                                        ,
                                        trainingNorms
#endif
#ifdef KNN_REUSE_HEAP
                                        ,
                                        heap
#endif
            );
        } catch (...) {
#pragma omp critical(knn_prediction_error)
            {
                if (!failure) {
                    failure = std::current_exception();
                }
            }
        }
    }

#endif
    if (failure) {
        std::rethrow_exception(failure);
    }

    return predictions;
}

#endif
