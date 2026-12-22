#include "dataset.hpp"
#include "distance.hpp"
#include "knn.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <iostream>
#include <stdexcept>

namespace {

void expectNear(double actual, long double expected) {
#ifdef KNN_FLOAT_ACCUM
    const auto tolerance = 2e-5L * std::max(1.0L, std::abs(expected));
#else
    const auto tolerance = 1e-10L * std::max(1.0L, std::abs(expected));
#endif
    if (!std::isfinite(actual) || std::abs(actual - expected) > tolerance) {
        throw std::runtime_error("Distance differs from reference");
    }
}

void testDistances() {
    // Deliberately offset the data, and exercise vector tails and zero length.
    std::array<float, 786> a{};
    std::array<float, 786> b{};
    for (std::size_t i = 0; i < a.size(); ++i) {
        a[i] = static_cast<float>(static_cast<int>(i % 19) - 9) / 7.0f;
        b[i] = static_cast<float>(static_cast<int>(i % 13) - 6) / 11.0f;
    }
    for (const std::size_t n : {0, 1, 3, 7, 8, 15, 16, 17, 783, 784, 785}) {
        long double squared = 0.0L;
        long double dot = 0.0L;
        long double normA = 0.0L;
        long double normB = 0.0L;
        for (std::size_t i = 0; i < n; ++i) {
            const long double x = a[i + 1];
            const long double y = b[i + 1];
            const long double diff = x - y;
            squared += diff * diff;
            dot += x * y;
            normA += x * x;
            normB += y * y;
        }
        expectNear(euclideanSquared(a.data() + 1, b.data() + 1, n), squared);
        long double cosine = 0.0L;
        if (normA != 0.0L && normB != 0.0L) {
            cosine = 1.0L - dot / (std::sqrt(normA) * std::sqrt(normB));
        } else if (normA != 0.0L || normB != 0.0L) {
            cosine = 1.0L;
        }
        expectNear(cosineDistance(a.data() + 1, b.data() + 1, n), cosine);
#ifdef KNN_PRECOMPUTE_NORMS
        expectNear(l2Norm(a.data() + 1, n), std::sqrt(normA));
        expectNear(l2Norm(b.data() + 1, n), std::sqrt(normB));
        expectNear(
            cosineDistanceWithNorms(
                a.data() + 1, b.data() + 1, n, l2Norm(a.data() + 1, n), l2Norm(b.data() + 1, n)),
            cosine);
#endif
    }
    // A valid 784-component integer distance that binary32 cannot represent exactly.
    std::array<float, 784> high{};
    std::array<float, 784> low{};
    high.fill(255.0f);
    high.back() = 0.0f;
    constexpr long double exact = 783.0L * 255.0L * 255.0L;
    const double measured = euclideanSquared(high.data(), low.data(), high.size());
    expectNear(measured, exact);
#ifdef KNN_FLOAT_ACCUM
    if (measured == exact) {
        throw std::runtime_error("Expected a binary32 rounding difference");
    }
#else
    if (measured != exact) {
        throw std::runtime_error("Expected exact binary64 integer distance");
    }
#endif
    const float zero[] = {0, 0};
    const float x[] = {1, 0};
    const float negative[] = {-1, 0};
    expectNear(cosineDistance(zero, zero, 2), 0.0L);
    expectNear(cosineDistance(zero, x, 2), 1.0L);
    expectNear(cosineDistance(x, negative, 2), 2.0L);
    expectNear(cosineDistance(x, x, 2), 0.0L);
#ifdef KNN_PRECOMPUTE_NORMS
    expectNear(cosineDistanceWithNorms(zero, zero, 2, 0.0, 0.0), 0.0L);
    expectNear(cosineDistanceWithNorms(zero, x, 2, 0.0, 1.0), 1.0L);
    expectNear(cosineDistanceWithNorms(x, zero, 2, 1.0, 0.0), 1.0L);
    expectNear(cosineDistanceWithNorms(x, negative, 2, 1.0, 1.0), 2.0L);
    expectNear(cosineDistanceWithNorms(x, x, 2, 1.0, 1.0), 0.0L);
#endif
}

void comparePredictions(const Dataset& training,
                        const Dataset& testing,
                        std::size_t count,
                        std::size_t largeK = 10) {
    for (const auto metric : {DistanceMetric::Euclidean, DistanceMetric::Cosine}) {
        for (const std::size_t k : {std::size_t{1}, std::size_t{5}, largeK}) {
            const auto sequential = predictSequential(training, testing, k, metric, count);
            const auto parallel = predictParallel(training, testing, k, metric, count);
            if (sequential != parallel) {
                throw std::runtime_error("Sequential and parallel predictions differ");
            }
            // Identical text across the scalar and SIMD builds iff every label matches.
            std::cout << (metric == DistanceMetric::Euclidean ? "euclidean" : "cosine")
                      << " k=" << k << ':';
            for (const auto label : sequential) {
                std::cout << ' ' << static_cast<int>(label);
            }
            std::cout << '\n';
        }
    }
}

} // namespace

int main() {
    try {
        testDistances();
        const Dataset edgeTraining{
            1,
            2,
            {0, 0, 1, 0, 2, 0, -1, 0, 0, 1, 0, -1, 1, 1, -1, -1, 1, -1, -1, 1},
            {8, 3, 2, 4, 5, 6, 7, 0, 9, 1}};
        const Dataset edgeTesting{1, 2, {0, 0, 1, 0, -1, 0, 0, 1}, {8, 3, 4, 5}};
        comparePredictions(edgeTraining, edgeTesting, edgeTesting.size());
        // Cross default tile boundaries and exercise partial tiles, ties and k > tile size.
        Dataset tiledTraining{1, 3, {}, {}};
        Dataset tiledTesting{1, 3, {}, {}};
        for (std::size_t i = 0; i < 529; ++i) {
            tiledTraining.pixels.insert(tiledTraining.pixels.end(),
                                        {float(i % 11), float(i % 7), float(i % 5)});
            tiledTraining.labels.push_back(static_cast<std::uint8_t>(i % 10));
        }
        for (std::size_t i = 0; i < 37; ++i) {
            tiledTesting.pixels.insert(tiledTesting.pixels.end(),
                                       {float(i % 11), float(i % 7), float(i % 5)});
            tiledTesting.labels.push_back(static_cast<std::uint8_t>(i % 10));
        }
        comparePredictions(tiledTraining, tiledTesting, 37);
        comparePredictions(tiledTraining, tiledTesting, 37, 300);
        const auto training =
            loadMNIST("data/mnist/train-images-idx3-ubyte", "data/mnist/train-labels-idx1-ubyte");
        const auto testing =
            loadMNIST("data/mnist/t10k-images-idx3-ubyte", "data/mnist/t10k-labels-idx1-ubyte");
        comparePredictions(training, testing, 20);
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << '\n';
        return 1;
    }
    return 0;
}
