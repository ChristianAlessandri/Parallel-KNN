#include "dataset.hpp"

#include <algorithm>
#include <array>
#include <filesystem>
#include <fstream>
#include <stdexcept>

namespace {

constexpr std::uint32_t IMAGES_MAGIC = 2051;
constexpr std::uint32_t LABELS_MAGIC = 2049;
constexpr std::uint32_t IMAGE_ROWS = 28;
constexpr std::uint32_t IMAGE_COLS = 28;
constexpr std::uintmax_t IMAGE_HEADER_BYTES = 16;
constexpr std::uintmax_t LABEL_HEADER_BYTES = 8;
constexpr std::uint8_t MAX_LABEL = 9;

struct ImageHeader {
    std::uint32_t count;
    std::uint32_t rows;
    std::uint32_t cols;
};

void readBytes(std::istream& file, std::uint8_t* buffer, std::size_t count, const char* error) {
    if (!file.read(reinterpret_cast<char*>(buffer), static_cast<std::streamsize>(count))) {
        throw std::runtime_error(error);
    }
}

std::uint32_t readBigEndian(std::istream& file) {
    std::array<std::uint8_t, 4> bytes{};
    readBytes(file, bytes.data(), bytes.size(), "Unable to read IDX header");

    return (static_cast<std::uint32_t>(bytes[0]) << 24) |
           (static_cast<std::uint32_t>(bytes[1]) << 16) |
           (static_cast<std::uint32_t>(bytes[2]) << 8) | static_cast<std::uint32_t>(bytes[3]);
}

ImageHeader readImageHeader(std::istream& file) {
    const auto magic = readBigEndian(file);
    const ImageHeader header{readBigEndian(file), readBigEndian(file), readBigEndian(file)};

    if (magic != IMAGES_MAGIC) {
        throw std::runtime_error("Invalid images magic number");
    }

    return header;
}

std::uint32_t readLabelCount(std::istream& file) {
    const auto magic = readBigEndian(file);
    const auto count = readBigEndian(file);

    if (magic != LABELS_MAGIC) {
        throw std::runtime_error("Invalid labels magic number");
    }

    return count;
}

void validateHeaders(const ImageHeader& images, std::uint32_t labels) {
    if (images.count != labels || images.count == 0) {
        throw std::runtime_error("Invalid number of images or labels");
    }

    if (images.rows != IMAGE_ROWS || images.cols != IMAGE_COLS) {
        throw std::runtime_error("Invalid MNIST image dimensions");
    }
}

void validateFileSizes(const std::string& imagesPath,
                       const std::string& labelsPath,
                       std::size_t totalPixels,
                       std::uint32_t numLabels) {
    if (std::filesystem::file_size(imagesPath) != IMAGE_HEADER_BYTES + totalPixels ||
        std::filesystem::file_size(labelsPath) != LABEL_HEADER_BYTES + numLabels) {
        throw std::runtime_error("Invalid IDX file size");
    }
}

void readPixels(std::istream& file, std::vector<float>& pixels, std::size_t count) {
    std::vector<std::uint8_t> rawPixels(count);
    readBytes(file, rawPixels.data(), rawPixels.size(), "Unable to read image data");

    pixels.resize(count);
    std::transform(rawPixels.begin(), rawPixels.end(), pixels.begin(), [](std::uint8_t pixel) {
        return static_cast<float>(pixel);
    });
}

void readLabels(std::istream& file, std::vector<std::uint8_t>& labels, std::size_t count) {
    labels.resize(count);
    readBytes(file, labels.data(), labels.size(), "Unable to read label data");

    for (const auto label : labels) {
        if (label > MAX_LABEL) {
            throw std::runtime_error("Invalid MNIST label");
        }
    }
}

} // namespace

Dataset loadMNIST(const std::string& imagesPath, const std::string& labelsPath) {
    std::ifstream imagesFile(imagesPath, std::ios::binary);
    std::ifstream labelsFile(labelsPath, std::ios::binary);

    if (!imagesFile) {
        throw std::runtime_error("Cannot open: " + imagesPath);
    }

    if (!labelsFile) {
        throw std::runtime_error("Cannot open: " + labelsPath);
    }

    const auto header = readImageHeader(imagesFile);
    const auto numLabels = readLabelCount(labelsFile);
    validateHeaders(header, numLabels);

    Dataset dataset;
    dataset.rows = header.rows;
    dataset.cols = header.cols;
    const std::size_t totalPixels = static_cast<std::size_t>(header.count) * dataset.dimensions();

    // Validate before allocating memory for the payload.
    validateFileSizes(imagesPath, labelsPath, totalPixels, numLabels);
    readPixels(imagesFile, dataset.pixels, totalPixels);
    readLabels(labelsFile, dataset.labels, numLabels);

    return dataset;
}
