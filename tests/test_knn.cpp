
#include "knn.hpp"

#include <iostream>
#include <stdexcept>

void expect(const char* name, bool condition) {
    if (!condition) {
        throw std::runtime_error(name);
    }

    std::cout << "[PASS] " << name << '\n';
}

template<class F>
void expectInvalid(const char* name, F test) {
    try {
        test();
    } catch (const std::invalid_argument&) {
        expect(name, true);
        return;
    }

    expect(name, false);
}

int main() {
    try {
        using enum DistanceMetric;

        const Dataset train{
            1, 2,
            {0, 0, 1, 0, 2, 0},
            {9, 4, 4}
        };

        const Dataset test{
            1, 2,
            {0, 0, 2, 0},
            {9, 4}
        };

        expect(
            "k=1",
            predictSequential(
                train, test, 1, Euclidean, 2
            ) == std::vector<std::uint8_t>{9, 4}
        );

        expect(
            "majority voting",
            predictSequential(
                train, test, 3, Euclidean, 1
            )[0] == 4
        );

        const Dataset tied{
            1, 2,
            {1, 0, -1, 0},
            {8, 2}
        };

        expect(
            "distance tie",
            predictSequential(
                tied, test, 1, Euclidean, 1
            )[0] == 8
        );

        expect(
            "vote tie",
            predictSequential(
                tied, test, 2, Euclidean, 1
            )[0] == 2
        );

        const Dataset metricTrain{
            1, 2,
            {2, 1, 4, 4},
            {3, 7}
        };

        const Dataset metricTest{
            1, 2,
            {2, 2},
            {7}
        };

        expect(
            "Euclidean metric",
            predictSequential(
                metricTrain, metricTest,
                1, Euclidean, 1
            )[0] == 3
        );

        expect(
            "Cosine metric",
            predictSequential(
                metricTrain, metricTest,
                1, Cosine, 1
            )[0] == 7
        );

        expectInvalid("k=0", [&] {
            predictSequential(
                train, test, 0, Euclidean, 1
            );
        });

        expectInvalid("k too large", [&] {
            predictSequential(
                train, test, 4, Euclidean, 1
            );
        });

        expectInvalid("count too large", [&] {
            predictSequential(
                train, test, 1, Euclidean, 3
            );
        });

        const Dataset wrong{
            1, 1,
            {0},
            {0}
        };

        expectInvalid("dimension mismatch", [&] {
            predictSequential(
                train, wrong, 1, Euclidean, 1
            );
        });

        std::cout << "\nAll k-NN tests passed.\n";

    } catch (const std::exception& e) {
        std::cerr << "Error: "
                  << e.what() << '\n';

        return 1;
    }

    return 0;
}
