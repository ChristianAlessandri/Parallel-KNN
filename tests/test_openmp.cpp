
#include <iostream>
#include <omp.h>

int main() {
    std::cout << "OpenMP version: " << _OPENMP << '\n';
    std::cout << "Available processors: "
              << omp_get_num_procs() << '\n';

    #pragma omp parallel
    {
        int id = omp_get_thread_num();
        int total = omp_get_num_threads();

        #pragma omp critical
        {
            std::cout << "Hello from thread "
                      << id << " / " << total << '\n';
        }
    }

    return 0;
}
