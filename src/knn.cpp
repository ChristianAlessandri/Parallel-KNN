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

std::uint8_t
predictOne(const Dataset& training, const float* query, std::size_t k, DistanceFn distance) {
    std::vector<Neighbor> heap;
    heap.reserve(k);

    const auto d = training.dimensions();

    // Find the k nearest neighbors
    for (std::size_t i = 0; i < training.size(); ++i) {

        // pair compares distance first, then training index for deterministic ties.
        const Neighbor candidate{distance(query, training.image(i), d), i};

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

    std::vector<std::uint8_t> predictions(count);

    for (std::size_t i = 0; i < count; ++i) {
        predictions[i] = predictOne(training, testing.image(i), k, distance);
    }

    return predictions;
}

#ifdef _OPENMP

std::vector<std::uint8_t> predictParallel(const Dataset& training,
                                          const Dataset& testing,
                                          std::size_t k,
                                          DistanceMetric metric,
                                          std::size_t count) {
    const auto distance = preparePrediction(training, testing, k, metric, count);

    std::vector<std::uint8_t> predictions(count);

    // Capture exceptions inside the OpenMP region and rethrow after the join.
    std::exception_ptr failure;

#pragma omp parallel for default(none)                                                             \
    shared(training, testing, k, count, distance, predictions, failure) schedule(runtime)
    for (std::size_t i = 0; i < count; ++i) {
        try {
            predictions[i] = predictOne(training, testing.image(i), k, distance);
        } catch (...) {
#pragma omp critical(knn_prediction_error)
            {
                if (!failure) {
                    failure = std::current_exception();
                }
            }
        }
    }

    if (failure) {
        std::rethrow_exception(failure);
    }

    return predictions;
}

#endif
