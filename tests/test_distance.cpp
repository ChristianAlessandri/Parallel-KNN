
#include "distance.hpp"

#include <cmath>
#include <iostream>
#include <stdexcept>
#include <string>

void expectNear(
    const char* name,
    double actual,
    double expected
) {
    constexpr double tolerance = 1e-9;

    if (!std::isfinite(actual) ||
        std::abs(actual - expected) > tolerance) {

        throw std::runtime_error(
            std::string(name) +
            ": unexpected result " +
            std::to_string(actual)
        );
    }

    std::cout << "[PASS] " << name << '\n';
}

int main() {
    try {
        const float a[] = {2, 2};
        const float b[] = {4, 4};

        const float x[] = {1, 0};
        const float y[] = {0, 1};

        const float negative[] = {-1, 0};
        const float zero[] = {0, 0};

        const float p[] = {1, 2, 3};
        const float q[] = {4, 6, 3};

        // Euclidean distance tests
        expectNear(
            "Euclidean: identical",
            euclideanSquared(a, a, 2),
            0.0
        );

        expectNear(
            "Euclidean: scaled",
            euclideanSquared(a, b, 2),
            8.0
        );

        expectNear(
            "Euclidean: 3D",
            euclideanSquared(p, q, 3),
            25.0
        );

        expectNear(
            "Euclidean: symmetry",
            euclideanSquared(q, p, 3),
            25.0
        );

        // Cosine distance tests
        expectNear(
            "Cosine: identical",
            cosineDistance(a, a, 2),
            0.0
        );

        expectNear(
            "Cosine: same direction",
            cosineDistance(a, b, 2),
            0.0
        );

        expectNear(
            "Cosine: orthogonal",
            cosineDistance(x, y, 2),
            1.0
        );

        expectNear(
            "Cosine: opposite",
            cosineDistance(x, negative, 2),
            2.0
        );

        expectNear(
            "Cosine: 45 degrees",
            cosineDistance(x, a, 2),
            1.0 - 1.0 / std::sqrt(2.0)
        );

        // Edge cases
        expectNear(
            "Cosine: one zero",
            cosineDistance(x, zero, 2),
            1.0
        );

        expectNear(
            "Cosine: both zero",
            cosineDistance(zero, zero, 2),
            0.0
        );

        std::cout
            << "\nAll distance tests passed.\n";

    } catch (const std::exception& e) {
        std::cerr << "Error: "
                  << e.what() << '\n';

        return 1;
    }

    return 0;
}
