#include "dataset.hpp"
#include "knn.hpp"
#include "metrics.hpp"

#include <charconv>
#include <chrono>
#include <exception>
#include <iomanip>
#include <iostream>
#include <span>
#include <stdexcept>
#include <string_view>

namespace {

struct Config {
    std::size_t k;
    DistanceMetric metric;
    std::string_view metricName;
    std::size_t count;
};

struct RunResult {
    ClassificationMetrics metrics;
    double elapsedSeconds;
};

std::size_t parseNumber(std::string_view text) {
    std::size_t value = 0;
    const auto [ptr, ec] = std::from_chars(text.data(), text.data() + text.size(), value);

    if (ec != std::errc{} || ptr != text.data() + text.size() || value == 0) {
        throw std::invalid_argument("Expected a positive integer");
    }

    return value;
}

DistanceMetric parseMetric(std::string_view name) {
    if (name == "euclidean") {
        return DistanceMetric::Euclidean;
    }
    if (name == "cosine") {
        return DistanceMetric::Cosine;
    }
    throw std::invalid_argument("Unknown distance metric");
}

Config parseArguments(char* argv[]) {
    const auto k = parseNumber(argv[1]);
    const std::string_view metricName = argv[2];
    const auto count = parseNumber(argv[3]);
    return {k, parseMetric(metricName), metricName, count};
}

void printConfiguration(const Config& config, const Dataset& training) {
#ifdef KNN_PARALLEL
    std::cout << "Mode: OpenMP\n";
#else
    std::cout << "Mode: sequential\n";
#endif

#ifdef KNN_SIMD
    std::cout << "Vectorization: SIMD\n";
#endif

#ifdef KNN_PRECOMPUTE_NORMS
    std::cout << "Norm cache: compiled\n";
#endif

#ifdef KNN_REUSE_HEAP
    std::cout << "Heap reuse: compiled\n";
#endif

#ifdef KNN_BLOCKING
    std::cout << "Cache blocking: compiled\n"
              << "Query block: " << KNN_QUERY_BLOCK << '\n'
              << "Training block: " << KNN_TRAIN_BLOCK << '\n';
#endif

#ifdef KNN_SOA
    std::cout << "Training layout: SoA\n";
#endif

#ifdef KNN_FLOAT_ACCUM
    std::cout << "Distance accumulation: float\n";
#endif

    std::cout << "Training samples: " << training.size() << '\n'
              << "Test samples: " << config.count << '\n'
              << "Dimensions: " << training.dimensions() << '\n'
              << "k: " << config.k << '\n'
              << "Metric: " << config.metricName << '\n';
}

RunResult classify(const Config& config,
                   const Dataset& training,
                   const Dataset& testing,
                   bool printPredictions) {
    const auto start = std::chrono::steady_clock::now();

#ifdef KNN_PARALLEL
    const auto predictions =
        predictParallel(training, testing, config.k, config.metric, config.count);
#else
    const auto predictions =
        predictSequential(training, testing, config.k, config.metric, config.count);
#endif

    const auto end = std::chrono::steady_clock::now();
    const double elapsed = std::chrono::duration<double>(end - start).count();

    if (printPredictions) {
        std::cout << "Predictions: ";
        for (const auto label : predictions) {
            std::cout << static_cast<char>('0' + label);
        }
        std::cout << '\n';
    }

    // The classifier has already validated count <= testing.size().
    // Compare only the prefix of labels corresponding to the predictions, without copying.
    const auto labels = std::span<const std::uint8_t>(testing.labels).first(predictions.size());
    return {evaluateClassification(predictions, labels), elapsed};
}

void printResults(const RunResult& result) {
    std::cout << std::fixed << std::setprecision(4);
    std::cout << "\nCorrect predictions: " << result.metrics.correct << " / "
              << result.metrics.total << '\n'
              << "Accuracy: " << result.metrics.accuracyPercent() << "%\n"
              << "Execution time: " << result.elapsedSeconds << " s\n";
}

} // namespace

int main(int argc, char* argv[]) {
    try {
        const bool printPredictions = argc == 5 && std::string_view(argv[4]) == "--predictions";
        if (argc != 4 && !printPredictions) {
            std::cerr << "Usage: " << argv[0]
                      << " <k> <euclidean|cosine> <count> [--predictions]\n";
            return 1;
        }

        const auto config = parseArguments(argv);
        std::cout << "Loading MNIST...\n";

        const Dataset training =
            loadMNIST("data/mnist/train-images-idx3-ubyte", "data/mnist/train-labels-idx1-ubyte");
        const Dataset testing =
            loadMNIST("data/mnist/t10k-images-idx3-ubyte", "data/mnist/t10k-labels-idx1-ubyte");

        printConfiguration(config, training);
        std::cout << "\nClassifying...\n";
        printResults(classify(config, training, testing, printPredictions));
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << '\n';
        return 1;
    }

    return 0;
}
