#ifndef METRICS_HPP
#define METRICS_HPP

#include <cstddef>
#include <cstdint>
#include <span>

struct ClassificationMetrics {
    std::size_t correct;
    std::size_t total;

    double accuracyPercent() const noexcept;
};

// Inputs must have the same nonzero size.
ClassificationMetrics evaluateClassification(std::span<const std::uint8_t> predictions,
                                             std::span<const std::uint8_t> labels);

#endif
