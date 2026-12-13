
#include "dataset.hpp"

#include <iostream>
#include <exception>
#include <stdexcept>

void printInfo(
    const Dataset& dataset,
    const char* name
) {
    std::cout << name << '\n';

    std::cout << "Samples: "
              << dataset.size() << '\n';

    std::cout << "Resolution: "
              << dataset.rows << " x "
              << dataset.cols << '\n';

    std::cout << "Dimensions: "
              << dataset.dimensions() << '\n';

    std::cout << "Total pixels: "
              << dataset.pixels.size() << '\n';

    std::cout << '\n';
}

void printImage(
    const Dataset& dataset,
    std::size_t index
) {
    const float* pixels = dataset.image(index);

    std::cout << "Label: "
              << static_cast<int>(dataset.labels[index])
              << '\n';

    const char palette[] = " .:-=+*#%@";

    for (std::size_t row = 0; row < dataset.rows; row++) {
        for (std::size_t col = 0; col < dataset.cols; col++) {

            const float pixel =
                pixels[row * dataset.cols + col];

            const int level =
                static_cast<int>(pixel * 9.0f / 255.0f);

            std::cout << palette[level]
                      << palette[level];
        }

        std::cout << '\n';
    }
}

int main() {
    try {
        const Dataset training = loadMNIST(
            "data/mnist/train-images-idx3-ubyte",
            "data/mnist/train-labels-idx1-ubyte"
        );

        const Dataset testing = loadMNIST(
            "data/mnist/t10k-images-idx3-ubyte",
            "data/mnist/t10k-labels-idx1-ubyte"
        );

        if (training.size() != 60000 ||
            testing.size() != 10000) {
            throw std::runtime_error(
                "Unexpected dataset size"
            );
        }

        printInfo(training, "Training set");
        printInfo(testing, "Test set");

        std::cout << "First training image:\n";
        printImage(training, 0);

        std::cout << "\nDataset test passed.\n";

    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << '\n';
        return 1;
    }

    return 0;
}
