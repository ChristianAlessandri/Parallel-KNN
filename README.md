# Parallel k-NN Classifier

## Optimization summary

The project implements exhaustive k-NN classification on the MNIST dataset, with sequential and OpenMP implementations.

The following optimizations have been evaluated:

- SIMD vectorization.
- Precomputed cosine norms.
- Thread-local heap reuse.
- Cache blocking.
- Array of Structures (AoS) versus Structure of Arrays (SoA).
- Single-precision versus double-precision distance accumulation.

### Selected configuration

The default cache-blocking configuration is 32 query samples and 128 training samples.

This configuration was selected after experimental tuning on an AMD Ryzen 5 7600X running Ubuntu 24.04 under WSL2.

The blocked AoS implementation with double-precision accumulation remains the optimized reference. The single-precision and SoA implementations are retained as experimental variants.

Single-precision accumulation can improve performance but may introduce rounding differences affecting neighbor selection. Identical predictions observed during testing do not guarantee numerical equivalence for all inputs.

All previous implementations remain available for performance comparison and reproducibility.

The cache-blocking parameters and SIMD architecture flags can be overridden through the Makefile and benchmark script.
