#include "metrics.hpp"

#include <stdexcept>

// Empty metrics are defined as zero accuracy; evaluateClassification rejects empty inputs.
double ClassificationMetrics::accuracyPercent() const noexcept {
    if (total == 0) {
        return 0.0;
    }

    return 100.0 * static_cast<double>(correct) / static_cast<double>(total);
}

ClassificationMetrics evaluateClassification(std::span<const std::uint8_t> predictions,
                                             std::span<const std::uint8_t> labels) {
    if (predictions.empty() || predictions.size() != labels.size()) {
        throw std::invalid_argument("Invalid prediction or label count");
    }

    std::size_t correct = 0;
    for (std::size_t i = 0; i < predictions.size(); ++i) {
        if (predictions[i] == labels[i]) {
            ++correct;
        }
    }

    return {correct, predictions.size()};
}
