#include "metrics.hpp"

#include <array>
#include <cmath>
#include <exception>
#include <iostream>
#include <stdexcept>

namespace {

void expect(const char* name, bool condition) {
    if (!condition) {
        throw std::runtime_error(name);
    }
    std::cout << "[PASS] " << name << '\n';
}

template <class F> void expectInvalid(const char* name, F test) {
    try {
        test();
    } catch (const std::invalid_argument&) {
        expect(name, true);
        return;
    }
    expect(name, false);
}

} // namespace

int main() {
    try {
        const std::array<std::uint8_t, 4> labels{0, 1, 2, 3};
        const std::array<std::uint8_t, 4> partial{0, 1, 9, 3};
        const std::array<std::uint8_t, 4> wrong{9, 9, 9, 9};
        const std::array<std::uint8_t, 1> shortLabels{0};

        const auto result = evaluateClassification(partial, labels);
        expect("Correct and total", result.correct == 3 && result.total == 4);
        expect("Partial accuracy", std::abs(result.accuracyPercent() - 75.0) < 1e-9);
        expect("Perfect accuracy",
               evaluateClassification(labels, labels).accuracyPercent() == 100.0);
        expect("Zero accuracy", evaluateClassification(wrong, labels).accuracyPercent() == 0.0);
        expectInvalid("Mismatched sizes", [&] { evaluateClassification(partial, shortLabels); });
        expectInvalid("Empty inputs", [] { evaluateClassification({}, {}); });
        expect("Empty metrics convention", ClassificationMetrics{0, 0}.accuracyPercent() == 0.0);

        std::cout << "\nAll metrics tests passed.\n";
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << '\n';
        return 1;
    }
    return 0;
}
