
#include "knn.hpp"
#include "distance.hpp"

#include <algorithm>
#include <array>
#include <stdexcept>
#include <utility>

namespace {

using Neighbor = std::pair<double, std::size_t>;

using DistanceFn = double (*)(
    const float*,
    const float*,
    std::size_t
) noexcept;

void validateDataset(const Dataset& data) {
    const auto d = data.dimensions();

    if (d == 0 ||
        data.size() == 0 ||
        data.pixels.size() % d != 0 ||
        data.pixels.size() / d != data.size()) {

        throw std::invalid_argument(
            "Invalid dataset shape"
        );
    }

    for (auto label : data.labels) {
        if (label > 9) {
            throw std::invalid_argument(
                "Invalid label"
            );
        }
    }
}

std::uint8_t predictOne(
    const Dataset& training,
    const float* query,
    std::size_t k,
    DistanceFn distance
) {
    std::vector<Neighbor> heap;
    heap.reserve(k);

    const auto d = training.dimensions();

    // Find the k nearest neighbors
    for (std::size_t i = 0; i < training.size(); ++i) {

        const Neighbor candidate{
            distance(query, training.image(i), d),
            i
        };

        if (heap.size() < k) {
            heap.push_back(candidate);

            std::push_heap(
                heap.begin(),
                heap.end()
            );

        } else if (candidate < heap.front()) {

            std::pop_heap(
                heap.begin(),
                heap.end()
            );

            heap.back() = candidate;

            std::push_heap(
                heap.begin(),
                heap.end()
            );
        }
    }

    // Majority voting
    std::array<std::size_t, 10> votes{};

    for (const auto& neighbor : heap) {
        ++votes[training.labels[neighbor.second]];
    }

    return static_cast<std::uint8_t>(
        std::max_element(votes.begin(), votes.end())
        - votes.begin()
    );
}

} // namespace

std::vector<std::uint8_t> predictSequential(
    const Dataset& training,
    const Dataset& testing,
    std::size_t k,
    DistanceMetric metric,
    std::size_t count
) {
    validateDataset(training);
    validateDataset(testing);

    if (training.dimensions() != testing.dimensions()) {
        throw std::invalid_argument(
            "Incompatible dimensions"
        );
    }

    if (k == 0 || k > training.size()) {
        throw std::invalid_argument("Invalid k");
    }

    if (count == 0 || count > testing.size()) {
        throw std::invalid_argument(
            "Invalid test count"
        );
    }

    DistanceFn distance = nullptr;

    switch (metric) {
        case DistanceMetric::Euclidean:
            distance = euclideanSquared;
            break;

        case DistanceMetric::Cosine:
            distance = cosineDistance;
            break;

        default:
            throw std::invalid_argument(
                "Unknown metric"
            );
    }

    std::vector<std::uint8_t> predictions(count);

    // Sequential classification
    for (std::size_t i = 0; i < count; ++i) {
        predictions[i] = predictOne(
            training,
            testing.image(i),
            k,
            distance
        );
    }

    return predictions;
}
