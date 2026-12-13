
#ifndef DATASET_HPP
#define DATASET_HPP

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

struct Dataset {
    std::size_t rows = 0;
    std::size_t cols = 0;

    std::vector<float> pixels;
    std::vector<std::uint8_t> labels;

    // Returns the number of images
    std::size_t size() const noexcept {
        return labels.size();
    }

    // Returns the number of pixels per image
    std::size_t dimensions() const noexcept {
        return rows * cols;
    }

    // Returns a pointer to the pixel data of the image at the given index
    // Precondition: index < size()
    const float* image(std::size_t index) const noexcept {
        return pixels.data() + index * dimensions();
    }
};

// Loads images and labels from the MNIST dataset files
Dataset loadMNIST(
    const std::string& imagesPath,
    const std::string& labelsPath
);

#endif
