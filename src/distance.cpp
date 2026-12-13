
#include "distance.hpp"

#include <algorithm>
#include <cmath>

double euclideanSquared(
    const float* a,
    const float* b,
    std::size_t dimensions
) noexcept {
    double sum = 0.0;

    for (std::size_t i = 0; i < dimensions; ++i) {
        const double diff =
            static_cast<double>(a[i]) - b[i];

        sum += diff * diff;
    }

    return sum;
}

double cosineDistance(
    const float* a,
    const float* b,
    std::size_t dimensions
) noexcept {
    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (std::size_t i = 0; i < dimensions; ++i) {
        const double x = a[i];
        const double y = b[i];

        dot += x * y;
        normA += x * x;
        normB += y * y;
    }

    // Handle zero vectors
    if (normA == 0.0 && normB == 0.0) {
        return 0.0;
    }

    if (normA == 0.0 || normB == 0.0) {
        return 1.0;
    }

    const double similarity =
        dot / (std::sqrt(normA) * std::sqrt(normB));

    return 1.0 - std::clamp(similarity, -1.0, 1.0);
}
