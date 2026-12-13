
#ifndef KNN_HPP
#define KNN_HPP

#include "dataset.hpp"

#include <cstddef>
#include <cstdint>
#include <vector>

enum class DistanceMetric { Euclidean, Cosine };

std::vector<std::uint8_t> predictSequential(const Dataset& training,
                                            const Dataset& testing,
                                            std::size_t k,
                                            DistanceMetric metric,
                                            std::size_t count);

#ifdef _OPENMP

std::vector<std::uint8_t> predictParallel(const Dataset& training,
                                          const Dataset& testing,
                                          std::size_t k,
                                          DistanceMetric metric,
                                          std::size_t count);

#endif
#endif
