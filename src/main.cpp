
#include "dataset.hpp"
#include "knn.hpp"

#include <charconv>
#include <chrono>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string_view>

std::size_t parseNumber(std::string_view text) {
    std::size_t value = 0;

    const auto [ptr, ec] = std::from_chars(
        text.data(),
        text.data() + text.size(),
        value
    );

    if (ec != std::errc{} ||
        ptr != text.data() + text.size() ||
        value == 0) {

        throw std::invalid_argument(
            "Expected a positive integer"
        );
    }

    return value;
}

int main(int argc, char* argv[]) {
    try {
        if (argc != 4) {
            std::cerr
                << "Usage: " << argv[0]
                << " <k> <euclidean|cosine> <count>\n";

            return 1;
        }

        const std::size_t k = parseNumber(argv[1]);
        const std::string_view metricName = argv[2];
        const std::size_t count = parseNumber(argv[3]);

        DistanceMetric metric;

        if (metricName == "euclidean") {
            metric = DistanceMetric::Euclidean;
        } else if (metricName == "cosine") {
            metric = DistanceMetric::Cosine;
        } else {
            throw std::invalid_argument(
                "Unknown distance metric"
            );
        }

        std::cout << "Loading MNIST...\n";

        const Dataset training = loadMNIST(
            "data/mnist/train-images-idx3-ubyte",
            "data/mnist/train-labels-idx1-ubyte"
        );

        const Dataset testing = loadMNIST(
            "data/mnist/t10k-images-idx3-ubyte",
            "data/mnist/t10k-labels-idx1-ubyte"
        );

        std::cout << "Mode: sequential\n"
                  << "Training samples: "
                  << training.size() << '\n'
                  << "Test samples: " << count << '\n'
                  << "Dimensions: "
                  << training.dimensions() << '\n'
                  << "k: " << k << '\n'
                  << "Metric: " << metricName << '\n';

        std::cout << "\nClassifying...\n";

        const auto start =
            std::chrono::steady_clock::now();

        const auto predictions = predictSequential(
            training,
            testing,
            k,
            metric,
            count
        );

        const auto end =
            std::chrono::steady_clock::now();

        // Evaluate accuracy
        std::size_t correct = 0;

        for (std::size_t i = 0; i < count; ++i) {
            if (predictions[i] == testing.labels[i]) {
                ++correct;
            }
        }

        const double accuracy =
            100.0 * static_cast<double>(correct) /
            static_cast<double>(count);

        const double elapsed =
            std::chrono::duration<double>(
                end - start
            ).count();

        std::cout << std::fixed
                  << std::setprecision(4);

        std::cout
            << "\nCorrect predictions: "
            << correct << " / " << count << '\n'
            << "Accuracy: " << accuracy << "%\n"
            << "Execution time: "
            << elapsed << " s\n";

    } catch (const std::exception& e) {
        std::cerr << "Error: "
                  << e.what() << '\n';

        return 1;
    }

    return 0;
}
