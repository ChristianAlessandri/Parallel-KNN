# Parallel-KNN

An exhaustive k-nearest neighbors (k-NN) classifier for handwritten digit recognition on MNIST, implemented in **C++20**, with **OpenMP** thread-level parallelism, SIMD vectorization and cache-aware optimizations.

This project was developed for a university Parallel Programming assignment. Its goal is to investigate how different parallelization and optimization strategies affect runtime, scalability, numerical correctness and classification accuracy. It deliberately keeps the original sequential implementation and all intermediate optimization levels available for reproducible comparisons.

## Contents

- [Quick start](#quick-start)
- [Dataset](#dataset)
- [Algorithm and implementation](#algorithm-and-implementation)
- [Build variants and parameters](#build-variants-and-parameters)
- [Correctness tests](#correctness-tests)
- [Benchmarking](#benchmarking)
- [Exploratory results](#exploratory-results)
- [Repository structure](#repository-structure)
- [References and license](#references-and-license)

## Quick start

### Requirements

- A Linux environment (native Linux or Ubuntu under WSL2 on Windows).
- GCC with C++20 and OpenMP support, GNU Make, Python 3, Bash, curl and gzip.
- Clang-Format for the optional code-formatting targets.
- Internet access for the initial MNIST download.

On Ubuntu:

```bash
sudo apt update
sudo apt install build-essential python3 curl gzip clang-format git
```

Clone this repository and open its root directory. Under WSL2, working in the Linux filesystem (e.g. `~/projects/Parallel-KNN`) rather than under `/mnt/c` is recommended.

```bash
make download
make -j
make run-sequential K=5 METRIC=euclidean COUNT=100
make run-parallel K=5 METRIC=cosine COUNT=100 THREADS=6
```

The program prints the classifier configuration, number of correct predictions, accuracy and classification time. The default `make` target builds the scalar and SIMD classifiers (sequential and OpenMP) and the OpenMP smoke test; the other optimization levels are built explicitly or through their run targets.

Run the selected optimized reference:

```bash
make -B run-parallel-simd-norms-heap-block \
    K=5 METRIC=euclidean COUNT=1000 THREADS=12
```

Run the experimental single-precision variant:

```bash
make -B run-parallel-precision \
    K=5 METRIC=cosine COUNT=1000 THREADS=12
```

The latter is still an exhaustive search, but its reduced numerical precision can change neighbor rankings. It is not a replacement for the reference classifier.

## Dataset

The classifier uses the standard MNIST training and test splits:

| Property              |                                      Value |
| --------------------- | -----------------------------------------: |
| Training samples      |                                     60,000 |
| Test samples          |                                     10,000 |
| Image resolution      |                                    28 × 28 |
| Vector dimensionality |                                        784 |
| Classes               |                            10 (digits 0–9) |
| Stored pixel type     | `float`, integer-valued pixels in [0, 255] |

`make download` downloads and decompresses the four IDX files into `data/mnist/`. The loader checks file magic numbers, dimensions, image/label counts, file sizes and label ranges. Datasets and build artifacts are not tracked in the repository.

Every run searches **all** training samples and classifies the first `COUNT` samples of the test set. Increasing `COUNT` changes the number of queries, not the size of the training set. No train/test reshuffling or fitting phase is performed. The benchmark records dataset SHA-256 checksums for reproducibility.

Dataset reference: [MNIST on OpenML](https://www.openml.org/d/554). The download script uses the [CVDF MNIST mirror](https://storage.googleapis.com/cvdf-datasets/mnist/).

## Algorithm and implementation

For each query vector, the classifier computes its distance from every training vector, retains the k nearest candidates in a bounded max-heap, and assigns the majority label of those neighbors. It never uses an approximate index or prunes the search space.

### Distance metrics

For query vector x and training vector y with D components:

- **Squared Euclidean distance:** $d(x,y)=\sum_{j=1}^{D}(x_j-y_j)^2$. Omitting the square root preserves neighbor ordering.
- **Cosine distance:** $d(x,y)=1-\frac{x\cdot y}{\lVert x\rVert_2\lVert y\rVert_2}$. Similarity is clamped to [-1, 1] to handle roundoff. Two zero vectors have distance 0; a zero vector compared with a nonzero vector has distance 1.

Deterministic ties are resolved by the original training index for equal distances and by the smallest digit label for equal vote counts. The heap compares pairs of distance and training index.

Let N be the training size, Q the number of queries, D the vector dimension and k the neighbor count. The exhaustive distance work is O(QND); heap maintenance adds at most O(QN log k), plus O(Qk) for voting (constant number of classes). The classifier does not materialize a full Q × N distance matrix. The unblocked sequential implementation needs O(k) scratch space per query; the blocked implementation retains up to O(Bq × k) heap entries per worker, where Bq is the query-block size. The SoA experiment additionally allocates a transposed training representation.

### Parallelization

The primary strategy is data parallelism over independent test queries:

- Unblocked builds distribute individual queries with `#pragma omp parallel for`.
- Blocked builds distribute query batches using `schedule(runtime)`.
- Training and test data and precomputed norms are shared read-only.
- Neighbor heaps and block scratch buffers are private to each worker; each worker writes only its own prediction positions.
- Exceptions are captured inside the parallel region under a named critical section and rethrown after the join.
- `#pragma omp simd` is used in selected numerical loops. The AoS kernels vectorize over vector components; the SoA kernels vectorize over independent training candidates.

### Optimization stages

| Stage          | Optimization                                                                                | Purpose                                                                              |
| -------------- | ------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| Scalar         | Baseline implementation                                                                     | Establish a correct sequential reference and measure thread-level parallelism alone. |
| SIMD           | Explicit vectorization                                                                      | Reduce distance-computation cost.                                                    |
| Norm cache     | Precompute cosine norms                                                                     | Avoid recomputing training norms for each query. Euclidean does not require norms.   |
| Heap reuse     | Reuse worker-local heap storage                                                             | Avoid repeated dynamic allocation when processing queries.                           |
| Cache blocking | Process query batches across training tiles                                                 | Improve cache reuse while preserving a heap across all training tiles.               |
| SoA            | Transpose training data into feature-major layout                                           | Compare candidate-wise SIMD with the sample-major AoS reference.                     |
| FP32           | Use a single-precision accumulator in the hot Euclidean and cached-cosine dot-product loops | Evaluate the performance–numerical precision trade-off.                              |

The selected cache-blocked AoS implementation uses **32 queries per batch and 128 training samples per tile**. The pixel data of these two blocks occupies approximately 490 KiB (excluding heaps, labels, norms and other data). The values were chosen through experimental tuning on the reference CPU, not assumed optimal for every platform or workload.

The FP64 path remains the optimized reference. The FP32 path uses IEEE binary32 accumulation for selected operations, while norms, cosine denominator, returned distances and heap comparisons remain double precision. An integer-valued sum for MNIST can reach 784 × 255² = 50,979,600, above the 2²⁴ range in which binary32 represents every integer exactly. Identical predictions in experiments therefore do not guarantee identical distances, neighbor sets or labels for all inputs.

Detailed development notes: [SIMD](README_SIMD.md), [norms](README_NORMS.md), [heap reuse](README_HEAP.md), [blocking](README_BLOCKING.md), [SoA](README_SOA.md), [precision](README_PRECISION.md). These notes preserve earlier experimental configurations; the current defaults are listed below.

## Build variants and parameters

All variants are compiled from the same C++ sources with distinct compile-time flags and output executables in `build/`.

| Implementation                  | Sequential build target | OpenMP build target              |
| ------------------------------- | ----------------------- | -------------------------------- |
| Scalar                          | `sequential`            | `parallel`                       |
| SIMD                            | `simd`                  | `parallel-simd`                  |
| SIMD + norms                    | `simd-norms`            | `parallel-simd-norms`            |
| + heap reuse                    | `simd-norms-heap`       | `parallel-simd-norms-heap`       |
| + cache blocking (AoS, FP64)    | `simd-norms-heap-block` | `parallel-simd-norms-heap-block` |
| Blocked SoA (experimental)      | `soa`                   | `parallel-soa`                   |
| Blocked AoS FP32 (experimental) | `precision`             | `parallel-precision`             |

Prefix a build target with `run-` to build and execute the corresponding classifier. Use `make help` to list the supported targets.

| Make variable     | Default   | Description                                                                        |
| ----------------- | --------- | ---------------------------------------------------------------------------------- |
| `K`               | 5         | Number of neighbors (1–60,000 for MNIST). Evaluate 1, 5 and 10 for the assignment. |
| `METRIC`          | euclidean | `euclidean` or `cosine`                                                            |
| `COUNT`           | 100       | Number of test samples (1–10,000)                                                  |
| `THREADS`         | 4         | Requested OpenMP thread count                                                      |
| `SCHEDULE`        | static    | `static`, `dynamic`, `guided`, optionally with chunk size (e.g. `dynamic,1`)       |
| `PLACES`          | cores     | OpenMP thread placement                                                            |
| `PROC_BIND`       | spread    | OpenMP thread binding                                                              |
| `QUERY_BLOCK`     | 32        | Queries in each blocked batch (compile time)                                       |
| `TRAIN_BLOCK`     | 128       | Training samples in each tile (compile time)                                       |
| `SIMD_ARCH_FLAGS` | empty     | Additional SIMD architecture flags                                                 |

When changing compile-time parameters or compiler flags, use `make -B` to force a fresh build. The default release build uses `-std=c++20 -O3 -march=native -Wall -Wextra`. Scalar builds explicitly disable GCC tree vectorization; SIMD builds use `-fopenmp-simd` or `-fopenmp` and explicit SIMD directives. No `-ffast-math` is used. Because `-march=native` targets the current processor, rebuild binaries on each machine.

Example with experimental block sizes and AVX2-width SIMD on the reference CPU:

```bash
make -B run-parallel-simd-norms-heap-block \
    QUERY_BLOCK=16 TRAIN_BLOCK=256 THREADS=8 \
    COUNT=1000 METRIC=cosine \
    SIMD_ARCH_FLAGS="-mno-avx512f -mprefer-vector-width=256"
```

You can also run the compiled executables directly from the project root:

```bash
./build/knn_sequential 5 euclidean 100 --predictions
OMP_NUM_THREADS=12 OMP_SCHEDULE=static OMP_PLACES=cores \
OMP_PROC_BIND=spread OMP_DYNAMIC=false \
    ./build/knn_parallel_simd_norms_heap_block 5 cosine 1000
```

The optional `--predictions` argument prints every predicted label outside the timed region.

## Correctness tests

Run the entire test suite with MNIST available:

```bash
make -B -j test THREADS=6
make format-check
```

The tests cover IDX loading, distance formulas, accuracy, invalid input, deterministic distance and voting ties, numerical SIMD comparisons, tile boundaries, partial tiles, and agreement between sequential and OpenMP predictions. Variant-specific tests compare predicted labels; the experimental FP32 tests allow numerical rounding and report cross-precision label differences rather than treating those differences alone as implementation failures.

To exercise alternative OpenMP schedules:

```bash
make run-block-tests run-soa-tests run-precision-tests THREADS=12 SCHEDULE=dynamic,1
make run-block-tests run-soa-tests run-precision-tests THREADS=12 SCHEDULE=guided,1
```

Compiler vectorization reports and assembly can be generated with `make simd-report`, `make soa-report` and `make precision-report`. Use the same architecture flags as in the measurements when inspecting the generated code. Reports and assembly are written to `build/`.

## Benchmarking

The Python benchmark runner recompiles selected variants, runs combinations of parameters and records timings, accuracy, configuration and reproducibility information.

```bash
python3 scripts/benchmark.py --help
```

### Compare optimization levels and strong scaling

Example of a fixed 1,000-query workload with all AoS optimization stages, including the experimental FP32 variant:

```bash
SIMD_ARCH_FLAGS="-mno-avx512f -mprefer-vector-width=256" \
python3 scripts/benchmark.py \
    --precision --metrics euclidean cosine --counts 1000 --k 5 \
    --threads 1 2 3 4 6 8 12 --schedules static \
    --query-block 32 --train-block 128 --repeats 5 --warmups 1
```

The `--precision` flag includes all preceding AoS levels and records individual predictions. Without `--focused`, the scalar sequential baseline is included, enabling overall speedup calculations. This campaign can take tens of minutes.

Other useful runner options:

- `--simd`: scalar and SIMD builds.
- `--norms`: add cached norms to SIMD (use `--metrics cosine` if not also selecting blocking).
- `--heap`: include heap reuse and preceding stages.
- `--blocking`: include blocked AoS and preceding stages.
- `--soa`: include SoA and preceding FP64 stages.
- `--precision --focused`: compare only blocked AoS FP64 and FP32 (sequential and OpenMP).
- `--soa --focused`: compare only blocked AoS and SoA.
- `--counts`, `--k`, `--threads`, `--schedules`: accept lists of values.
- `--repeats`, `--warmups`, `--seed`, `--places`, `--proc-bind`, `--output`: control measurements and output.

`--soa` and `--precision` are separate experiments and cannot be combined. Strong-scaling analysis holds the problem size fixed while varying the number of threads. For size-scaling experiments keep the training set unchanged and vary the number of query samples. For weak-scaling-style analysis, increase the number of queries proportionally with threads while keeping approximately constant query work per thread.

### Measurement methodology

- Use an optimized release build; keep compiler flags, dataset, affinity and environment constant within a comparison.
- Run multiple measurements (five by default), with warm-up runs; configuration order is shuffled in each round using a fixed seed.
- Each invocation runs in a fresh process. Warm-ups are separate invocations, not a guarantee of warm caches inside subsequent processes.
- The C++ timer uses `std::chrono::steady_clock` around classification. It includes validation, allocations, precomputed norms and any layout conversion that occur inside the classifier, but excludes dataset I/O, accuracy calculation and text output.
- Compare individual predicted labels for exact variants; `--precision` checks label reproducibility across all selected FP64 builds and separately across the FP32 family, and reports label disagreements between the two precision families. Without this option, the runner compares accuracy/counts rather than full label strings.
- Requested OpenMP thread counts are recorded; the current runner does not independently measure the actual team size. OpenMP dynamic adjustment is disabled.
- Use absolute mean times, median and sample standard deviation; keep all valid measurements and investigate high variability rather than selecting the best single run.
- Avoid heavy host workloads while measuring under WSL2. Do not mix independent native-Linux and WSL2 timings into a single speedup calculation.

### Output files and metrics

Each campaign creates a timestamped directory inside `results/` (or the chosen `--output` location):

| File            | Contents                                                                                               |
| --------------- | ------------------------------------------------------------------------------------------------------ |
| `raw.csv`       | One row per execution, including warm-ups                                                              |
| `summary.csv`   | Aggregated measured runs only: mean, median, standard deviation, min/max, accuracy and speedups        |
| `metadata.json` | Arguments, Git commit/status, system and compiler information, dataset and binary hashes, build status |
| `build.log`     | Compiler commands and build output                                                                     |
| `logs/`         | Individual classifier outputs                                                                          |

Only use completed campaigns for final comparisons. Preserve the raw measurements and metadata; use the following definitions when reporting speedup:

| Measure                                  | Definition                                                             |
| ---------------------------------------- | ---------------------------------------------------------------------- |
| Overall speedup (`speedup`)              | Mean scalar sequential time / mean time of selected configuration      |
| Thread speedup (`thread_speedup`)        | Mean sequential time of the same optimization level / mean OpenMP time |
| Thread efficiency (`efficiency_percent`) | 100 × thread speedup / requested thread count                          |
| Precision speedup (`precision_speedup`)  | Matching blocked FP64 time / blocked FP32 time                         |
| Accuracy                                 | 100 × correct classifications / number of test queries                 |

`summary.csv` also contains ratios for individual optimization stages where the matching reference is available. A missing reference is represented by an empty value, not zero. In focused experiments, the overall scalar speedup may therefore be unavailable.

## Exploratory results

**Reference environment:** AMD Ryzen 5 7600X (6 physical cores, 12 logical processors), 1 MiB L2 per core and 32 MiB shared L3; Windows 11 / Ubuntu 24.04 WSL2; GCC 13.3.0. Full details are in [docs/hardware.md](docs/hardware.md).

The final cache-blocking tuning campaign (2026-12-22, `tuning_final_20261222T145745Z`) compared three configurations using 1,000 test images, k = 5, static scheduling, 256-bit SIMD preference and five measured repetitions per configuration. The 32 × 128 configuration had the lowest mean time at 12 requested threads for both metrics and precision variants in that campaign.

| Metric    | Precision | Sequential mean | OpenMP mean (12T) | Thread speedup | Accuracy |
| --------- | --------- | --------------: | ----------------: | -------------: | -------: |
| Euclidean | FP64      |        5.0643 s |          0.9808 s |          5.16× |    96.1% |
| Euclidean | FP32      |        3.6863 s |          0.4585 s |          8.04× |    96.1% |
| Cosine    | FP64      |        4.9952 s |          0.8752 s |          5.71× |    97.1% |
| Cosine    | FP32      |        3.8102 s |          0.4575 s |          8.33× |    97.1% |

No label disagreements were observed between the selected FP32 and FP64 configurations for these 1,000 queries at k = 5. The results are **exploratory tuning results**, not the final performance evaluation and not speedups over the original scalar sequential implementation. The full test-set accuracy and the effects of k, scheduling and query count are still to be evaluated in the final campaigns.

The blocked AoS FP64 variant has been selected as the optimized reference; SoA and FP32 are retained as separate experimental variants. Cache parameters and the preferred instruction width can be overridden on other hardware.

## Repository structure

```text
Parallel-KNN/
├── include/           # Dataset, distance, classifier and metrics interfaces
├── src/               # C++ implementations and CLI entry point
├── tests/             # Unit tests, parallel and optimization agreement tests
├── scripts/           # Dataset download and benchmark runner
├── docs/              # Experimental hardware documentation
├── data/              # Downloaded datasets (ignored by Git)
├── build/             # Generated executables and vectorization reports
├── results/           # Benchmark runs
├── benchmarks/        # Reserved for benchmark-specific sources
├── Makefile
├── .clang-format
├── README.md
└── LICENSE
```

Development history is organized into Git commits and milestone tags. The optimization phase is represented by `v0.5.0`; final experimental evaluation and submission documentation follow.

## References and license

- [MNIST dataset (OpenML)](https://www.openml.org/d/554)
- [Nearest neighbors overview (scikit-learn)](https://scikit-learn.org/stable/modules/neighbors.html)
- [OpenMP specifications](https://www.openmp.org/specifications/)
- [GCC optimization options](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html)

The source code is distributed under the MIT license; see [LICENSE](LICENSE). MNIST is obtained separately through the dataset downloader.
