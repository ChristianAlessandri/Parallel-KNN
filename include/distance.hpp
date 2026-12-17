
#ifndef DISTANCE_HPP
#define DISTANCE_HPP

#include <cstddef>

double euclideanSquared(const float* a, const float* b, std::size_t dimensions) noexcept;

double cosineDistance(const float* a, const float* b, std::size_t dimensions) noexcept;

#ifdef KNN_PRECOMPUTE_NORMS
// Euclidean norm (not squared norm).
double l2Norm(const float* a, std::size_t dimensions) noexcept;

double cosineDistanceWithNorms(
    const float* a, const float* b, std::size_t dimensions, double normA, double normB) noexcept;
#endif

#endif
