
#ifndef DISTANCE_HPP
#define DISTANCE_HPP

#include <cstddef>

double euclideanSquared(
    const float* a,
    const float* b,
    std::size_t dimensions
) noexcept;

double cosineDistance(
    const float* a,
    const float* b,
    std::size_t dimensions
) noexcept;

#endif
