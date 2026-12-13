
#include "dataset.hpp"
#include "knn.hpp"

#include <iostream>
#include <stdexcept>
#include <string>

int main() {
    try {
        const Dataset training =
            loadMNIST("data/mnist/train-images-idx3-ubyte", "data/mnist/train-labels-idx1-ubyte");

        const Dataset testing =
            loadMNIST("data/mnist/t10k-images-idx3-ubyte", "data/mnist/t10k-labels-idx1-ubyte");

        constexpr std::size_t count = 20;

        for (const auto metric : {DistanceMetric::Euclidean, DistanceMetric::Cosine}) {
            const char* name = metric == DistanceMetric::Euclidean ? "Euclidean" : "Cosine";

            for (const std::size_t k : {1, 5, 10}) {

                const auto sequential = predictSequential(training, testing, k, metric, count);

                const auto parallel = predictParallel(training, testing, k, metric, count);

                if (sequential != parallel) {
                    throw std::runtime_error(std::string(name) +
                                             ": prediction mismatch, k=" + std::to_string(k));
                }

                std::cout << "[PASS] " << name << ", k=" << k << ": predictions match\n";
            }
        }

        // Verify deterministic tie-breaking
        const Dataset tied{1, 2, {1, 0, -1, 0}, {8, 2}};

        const Dataset query{1, 2, {0, 0}, {8}};

        if (predictParallel(tied, query, 1, DistanceMetric::Euclidean, 1)[0] != 8) {
            throw std::runtime_error("Parallel distance tie failed");
        }

        std::cout << "[PASS] Distance tie\n";

        if (predictParallel(tied, query, 2, DistanceMetric::Euclidean, 1)[0] != 2) {
            throw std::runtime_error("Parallel vote tie failed");
        }

        std::cout << "[PASS] Vote tie\n";

        std::cout << "\nAll parallel tests passed.\n";

    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << '\n';

        return 1;
    }

    return 0;
}
