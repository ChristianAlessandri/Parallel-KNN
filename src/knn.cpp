#include "knn.hpp"
#include "distance.hpp"

#include <algorithm>
#include <array>
#include <exception>
#include <stdexcept>
#include <utility>

#if defined(KNN_SOA) && (!defined(KNN_BLOCKING) || !defined(KNN_SIMD))
#error "SoA requires blocking and SIMD"
#endif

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
#define KNN_QUERY_BLOCK 32
#endif
#ifndef KNN_TRAIN_BLOCK
#define KNN_TRAIN_BLOCK 128
#endif
static_assert(KNN_QUERY_BLOCK > 0 && KNN_TRAIN_BLOCK > 0);
constexpr std::size_t QUERY_BLOCK = KNN_QUERY_BLOCK;
constexpr std::size_t TRAIN_BLOCK = KNN_TRAIN_BLOCK;

#ifdef KNN_SOA
// Global feature-major storage. Tiled copy preserves locality during conversion.
std::vector<float> transposeTraining(const Dataset& training) {
    const auto n = training.size();
    const auto d = training.dimensions();
    std::vector<float> result(training.pixels.size());
    constexpr std::size_t TILE = 32;
    for (std::size_t i = 0; i < n; i += std::min(TILE, n - i)) {
        const auto iEnd = i + std::min(TILE, n - i);
        for (std::size_t f = 0; f < d; f += std::min(TILE, d - f)) {
            const auto fEnd = f + std::min(TILE, d - f);
            for (std::size_t feature = f; feature < fEnd; ++feature) {
                for (std::size_t sample = i; sample < iEnd; ++sample) {
                    result[feature * n + sample] = training.image(sample)[feature];
                }
            }
        }
    }
    return result;
}

// SIMD lanes correspond to independent candidates, not image dimensions.
void accumulateSoA(const float* query,
                   const std::vector<float>& transposed,
                   std::size_t n,
                   std::size_t d,
                   std::size_t begin,
                   std::size_t length,
                   bool cosine,
                   std::vector<double>& sums) {
    sums.resize(length);
    std::fill(sums.begin(), sums.end(), 0.0);
    auto* accum = sums.data();
    if (cosine) {
        for (std::size_t f = 0; f < d; ++f) {
            const double x = query[f];
            const float* values = transposed.data() + f * n + begin;
#pragma omp simd
            for (std::size_t j = 0; j < length; ++j) {
                accum[j] += x * static_cast<double>(values[j]);
            }
        }
    } else {
        for (std::size_t f = 0; f < d; ++f) {
            const double x = query[f];
            const float* values = transposed.data() + f * n + begin;
#pragma omp simd
            for (std::size_t j = 0; j < length; ++j) {
                const double diff = x - static_cast<double>(values[j]);
                accum[j] += diff * diff;
            }
        }
    }
}

double cosineFromDot(double dot, double normA, double normB) noexcept {
    if (normA == 0.0 && normB == 0.0) {
        return 0.0;
    }
    if (normA == 0.0 || normB == 0.0) {
        return 1.0;
    }
    return 1.0 - std::clamp(dot / (normA * normB), -1.0, 1.0);
}
#endif

struct QueryState {
    std::vector<Neighbor> heap;
    double norm = 0.0;
#ifdef KNN_SOA
    std::vector<double> sums;
#endif
};

// One worker owns a batch of queries and its scratch space. Every heap survives
// all training tiles; the original training index remains the tie breaker.
void predictBlock(const Dataset& training,
                  const Dataset& testing,
                  std::size_t first,
                  std::size_t count,
                  std::size_t k,
                  [[maybe_unused]] DistanceFn distance,
                  const std::vector<double>& trainingNorms,
#ifdef KNN_SOA
                  const std::vector<float>& trainingSoA,
#endif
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
#ifdef KNN_SOA
            accumulateSoA(
                query, trainingSoA, training.size(), d, begin, end - begin, cached, state.sums);
#endif
            for (std::size_t i = begin; i < end; ++i) {
#ifdef KNN_SOA
                const double value =
                    cached ? cosineFromDot(state.sums[i - begin], state.norm, trainingNorms[i])
                           : state.sums[i - begin];
#else
                const double value =
                    cached ? cosineDistanceWithNorms(
                                 query, training.image(i), d, state.norm, trainingNorms[i])
                           : distance(query, training.image(i), d);
#endif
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
#ifdef KNN_SOA
    const auto trainingSoA = transposeTraining(training);
#endif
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
#ifdef KNN_SOA
                     trainingSoA,
#endif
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
#ifdef KNN_SOA
    const auto trainingSoA = transposeTraining(training);
#endif
    std::vector<QueryState> scratch;
    const auto batches = count / QUERY_BLOCK + (count % QUERY_BLOCK != 0);
    std::exception_ptr failure;
#ifdef KNN_SOA
#pragma omp parallel for default(none) shared(training,                                            \
                                                  testing,                                         \
                                                  k,                                               \
                                                  count,                                           \
                                                  distance,                                        \
                                                  trainingNorms,                                   \
                                                  trainingSoA,                                     \
                                                  predictions,                                     \
                                                  failure,                                         \
                                                  batches) private(scratch) schedule(runtime)
#else
#pragma omp parallel for default(none) shared(training,                                            \
                                                  testing,                                         \
                                                  k,                                               \
                                                  count,                                           \
                                                  distance,                                        \
                                                  trainingNorms,                                   \
                                                  predictions,                                     \
                                                  failure,                                         \
                                                  batches) private(scratch) schedule(runtime)
#endif
    for (std::size_t batch = 0; batch < batches; ++batch) {
        try {
            predictBlock(training,
                         testing,
                         batch * QUERY_BLOCK,
                         count,
                         k,
                         distance,
                         trainingNorms,
#ifdef KNN_SOA
                         trainingSoA,
#endif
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
