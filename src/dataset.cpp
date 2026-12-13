
#include "dataset.hpp"

#include <algorithm>
#include <array>
#include <filesystem>
#include <fstream>
#include <stdexcept>

namespace {

std::uint32_t readBigEndian(std::istream& file) {
    std::array<std::uint8_t, 4> bytes{};

    if (!file.read(
            reinterpret_cast<char*>(bytes.data()),
            bytes.size())) {
        throw std::runtime_error(
            "Unable to read IDX header"
        );
    }

    return
        (static_cast<std::uint32_t>(bytes[0]) << 24) |
        (static_cast<std::uint32_t>(bytes[1]) << 16) |
        (static_cast<std::uint32_t>(bytes[2]) << 8)  |
         static_cast<std::uint32_t>(bytes[3]);
}

} // namespace

Dataset loadMNIST(
    const std::string& imagesPath,
    const std::string& labelsPath
) {
    std::ifstream imagesFile(
        imagesPath, std::ios::binary
    );

    std::ifstream labelsFile(
        labelsPath, std::ios::binary
    );

    if (!imagesFile) {
        throw std::runtime_error(
            "Cannot open: " + imagesPath
        );
    }

    if (!labelsFile) {
        throw std::runtime_error(
            "Cannot open: " + labelsPath
        );
    }

    // Read images header
    const auto imagesMagic = readBigEndian(imagesFile);
    const auto numImages = readBigEndian(imagesFile);
    const auto rows = readBigEndian(imagesFile);
    const auto cols = readBigEndian(imagesFile);

    if (imagesMagic != 2051) {
        throw std::runtime_error(
            "Invalid images magic number"
        );
    }

    // Read labels header
    const auto labelsMagic = readBigEndian(labelsFile);
    const auto numLabels = readBigEndian(labelsFile);

    if (labelsMagic != 2049) {
        throw std::runtime_error(
            "Invalid labels magic number"
        );
    }

    if (numImages != numLabels || numImages == 0) {
        throw std::runtime_error(
            "Invalid number of images or labels"
        );
    }

    if (rows != 28 || cols != 28) {
        throw std::runtime_error(
            "Invalid MNIST image dimensions"
        );
    }

    Dataset dataset;
    dataset.rows = rows;
    dataset.cols = cols;

    const std::size_t totalPixels =
        static_cast<std::size_t>(numImages) *
        dataset.dimensions();

    // Validate file sizes before allocation
    if (std::filesystem::file_size(imagesPath)
            != 16ULL + totalPixels ||
        std::filesystem::file_size(labelsPath)
            != 8ULL + numLabels) {
        throw std::runtime_error(
            "Invalid IDX file size"
        );
    }

    // Read raw pixel values
    std::vector<std::uint8_t> rawPixels(totalPixels);

    if (!imagesFile.read(
            reinterpret_cast<char*>(rawPixels.data()),
            rawPixels.size())) {
        throw std::runtime_error(
            "Unable to read image data"
        );
    }

    // Convert pixels from uint8_t to float
    dataset.pixels.resize(totalPixels);

    std::transform(
        rawPixels.begin(),
        rawPixels.end(),
        dataset.pixels.begin(),
        [](std::uint8_t pixel) {
            return static_cast<float>(pixel);
        }
    );

    // Read labels
    dataset.labels.resize(numLabels);

    if (!labelsFile.read(
            reinterpret_cast<char*>(dataset.labels.data()),
            dataset.labels.size())) {
        throw std::runtime_error(
            "Unable to read label data"
        );
    }

    for (const auto label : dataset.labels) {
        if (label > 9) {
            throw std::runtime_error(
                "Invalid MNIST label"
            );
        }
    }

    return dataset;
}
