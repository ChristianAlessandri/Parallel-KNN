#include "distance.hpp"

#include <algorithm>
#include <cmath>

// The experimental float build changes only the two hot AoS distance accumulators.
namespace {
#ifdef KNN_FLOAT_ACCUM
using DistanceAccumulator = float;
#else
using DistanceAccumulator = double;
#endif
} // namespace

// Squared distance preserves the nearest-neighbor ordering without a square root.
double euclideanSquared(const float* a, const float* b, std::size_t dimensions) noexcept {
    DistanceAccumulator sum = 0;

#ifdef KNN_SIMD
#pragma omp simd reduction(+ : sum)
#endif
    for (std::size_t i = 0; i < dimensions; ++i) {
        const DistanceAccumulator diff = static_cast<DistanceAccumulator>(a[i]) - b[i];

        sum += diff * diff;
    }

    return sum;
}

double cosineDistance(const float* a, const float* b, std::size_t dimensions) noexcept {
    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;

#ifdef KNN_SIMD
#pragma omp simd reduction(+ : dot, normA, normB)
#endif
    for (std::size_t i = 0; i < dimensions; ++i) {
        const double x = a[i];
        const double y = b[i];

        dot += x * y;
        normA += x * x;
        normB += y * y;
    }

    // Convention: two zero vectors have distance 0; one zero vector has distance 1.
    if (normA == 0.0 && normB == 0.0) {
        return 0.0;
    }

    if (normA == 0.0 || normB == 0.0) {
        return 1.0;
    }

    const double similarity = dot / (std::sqrt(normA) * std::sqrt(normB));

    // Clamp to compensate for floating-point roundoff.
    return 1.0 - std::clamp(similarity, -1.0, 1.0);
}

#ifdef KNN_PRECOMPUTE_NORMS
// Compute the norm once per image, preserving the original double precision.
double l2Norm(const float* a, std::size_t dimensions) noexcept {
    double squared = 0.0;
#ifdef KNN_SIMD
#pragma omp simd reduction(+ : squared)
#endif
    for (std::size_t i = 0; i < dimensions; ++i) {
        const double x = a[i];
        squared += x * x;
    }
    return std::sqrt(squared);
}

double cosineDistanceWithNorms(
    const float* a, const float* b, std::size_t dimensions, double normA, double normB) noexcept {
    if (normA == 0.0 && normB == 0.0) {
        return 0.0;
    }
    if (normA == 0.0 || normB == 0.0) {
        return 1.0;
    }

    DistanceAccumulator dot = 0;
#ifdef KNN_SIMD
#pragma omp simd reduction(+ : dot)
#endif
    for (std::size_t i = 0; i < dimensions; ++i) {
        const DistanceAccumulator x = a[i];
        const DistanceAccumulator y = b[i];
        dot += x * y;
    }

    return 1.0 - std::clamp(static_cast<double>(dot) / (normA * normB), -1.0, 1.0);
}
#endif
