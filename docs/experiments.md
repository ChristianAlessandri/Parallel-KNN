# Experiment index and reproduction guide

The archived CSVs, metadata and individual run logs are the authoritative measurement record. The final campaigns compare measured arithmetic means within a single campaign; earlier experiments are retained for development history and tuning. The program performs exhaustive search of all 60,000 MNIST training samples for each test query.

## Final campaign index

| Campaign                               | Configurations | Measurements | Warm-ups | Archived input                                                                                             |
| -------------------------------------- | -------------: | -----------: | -------: | ---------------------------------------------------------------------------------------------------------- |
| Smoke check                            |             36 |           36 |        0 | [precision_20261222T153450_832887Z](../results/final/00_smoke/precision_20261222T153450_832887Z/)          |
| Strong scaling and optimization levels |             96 |          480 |       96 | [precision_20261222T153555_584242Z](../results/final/01_strong_scaling/precision_20261222T153555_584242Z/) |
| Scheduling policies                    |             76 |          380 |       76 | [precision_20261222T164914_215233Z](../results/final/02_scheduling/precision_20261222T164914_215233Z/)     |
| Query-size / weak scaling              |            168 |          840 |      168 | [precision_20261222T171527_279383Z](../results/final/03_size_scaling/precision_20261222T171527_279383Z/)   |
| Full test-set evaluation               |             24 |           72 |       24 | [precision_20261222T183523_858746Z](../results/final/04_k_full/precision_20261222T183523_858746Z/)         |
| Final memory-layout comparison         |             16 |           80 |       16 | [soa_20261222T191730_592083Z](../results/final/05_soa_final/soa_20261222T191730_592083Z/)                  |

Total: 416 groups, 1,888 measured runs and 380 warm-ups (2,268 invocations). Smoke tests use one measured run and zero warm-ups and are not used to estimate performance variability. The complete archive contains 30 campaigns, 764 groups and 3,800 classifier invocations.

## Verify the archived results

```bash
make verify-results
make plots
```

The checker reads metadata, raw and summary CSVs, and matching run logs. It checks group membership, repetitions, timing statistics, prediction counts and recorded full label strings (including the matched FP32 versus FP64 disagreement count). It does not rerun or certify the classifier against MNIST ground truth. Compiler output for older archives is stored in `metadata.json` even if `build.log` is absent. The plot target regenerates figures into `build/reproduced_figures/` by default. Matplotlib and NumPy are required for plots only.

## Rerun a final campaign

Run from the root of the repository on a compatible Linux/WSL2 system. Install the toolchain and MNIST first using the [quick start](../README.md#quick-start). These are the recorded experiment settings; do not assume the same timing on other hardware. The x86-specific flags below reproduce the measured SIMD preference on the Ryzen 5 7600X. The runner forces a fresh build for the selected variants.

Set the common compiler option once in the current shell:

```bash
export SIMD_ARCH_FLAGS="-mno-avx512f -mprefer-vector-width=256"
```

The commands use the original output directories; the runner creates a new timestamped directory for each rerun, not an overwrite of the archive. They are separate experiments. No need to rerun them to regenerate figures.

### 00. Smoke check

```bash
python3 scripts/benchmark.py \
    --precision \
    --metrics euclidean cosine \
    --counts 100 --k 5 \
    --threads 1 4 \
    --schedules static \
    --query-block 32 --train-block 128 \
    --repeats 1 --warmups 0 \
    --seed 42 --places cores --proc-bind spread \
    --output results/final/00_smoke
```

### 01. Strong scaling and optimization levels

```bash
python3 scripts/benchmark.py \
    --precision \
    --metrics euclidean cosine \
    --counts 1000 --k 5 \
    --threads 1 2 3 4 6 8 12 \
    --schedules static \
    --query-block 32 --train-block 128 \
    --repeats 5 --warmups 1 \
    --seed 42 --places cores --proc-bind spread \
    --output results/final/01_strong_scaling
```

### 02. Scheduling policies

```bash
python3 scripts/benchmark.py \
    --precision \
    --focused \
    --metrics euclidean cosine \
    --counts 1000 --k 5 \
    --threads 6 8 12 \
    --schedules static static,1 dynamic,1 dynamic,4 guided,1 guided,4 \
    --query-block 32 --train-block 128 \
    --repeats 5 --warmups 1 \
    --seed 42 --places cores --proc-bind spread \
    --output results/final/02_scheduling
```

### 03. Query-size / weak scaling

```bash
python3 scripts/benchmark.py \
    --precision \
    --focused \
    --metrics euclidean cosine \
    --counts 128 256 512 768 1024 1536 --k 5 \
    --threads 1 2 4 6 8 12 \
    --schedules static \
    --query-block 32 --train-block 128 \
    --repeats 5 --warmups 1 \
    --seed 42 --places cores --proc-bind spread \
    --output results/final/03_size_scaling
```

### 04. Full test-set evaluation

```bash
python3 scripts/benchmark.py \
    --precision \
    --focused \
    --metrics euclidean cosine \
    --counts 10000 --k 1 5 10 \
    --threads 12 \
    --schedules static \
    --query-block 32 --train-block 128 \
    --repeats 3 --warmups 1 \
    --seed 42 --places cores --proc-bind spread \
    --output results/final/04_k_full
```

### 05. Final memory-layout comparison

```bash
python3 scripts/benchmark.py \
    --soa \
    --focused \
    --metrics euclidean cosine \
    --counts 1000 --k 5 \
    --threads 6 8 12 \
    --schedules static \
    --query-block 32 --train-block 128 \
    --repeats 5 --warmups 1 \
    --seed 42 --places cores --proc-bind spread \
    --output results/final/05_soa_final
```

## Exploratory archive

The other 24 campaigns cover scalar, SIMD instruction-width comparisons (AVX2 and AVX-512), cached norms, heap reuse, blocking, SoA, FP32 accumulation and tile-size tuning. Find them under [results/](../results/). They are not mixed with the final campaigns to calculate speedup.

The three candidates in the final tile-size comparison are recorded in [tuning_final_20261222T145745Z](../results/tuning_final_20261222T145745Z/). At 12 requested threads, 32 × 128 gave the lowest observed mean for each metric and precision variant in that campaign.

## Analyses and figures

- [Reference hardware](hardware.md)
- [Strong scaling and optimization stages](strong_scaling.md)
- [Scheduling](scheduling.md)
- [Size scaling](size_scaling.md)
- [Full test set and memory layout](final_evaluation.md)

The raw logs include the original execution paths and hardware metadata for reproducibility. Review them before making a repository public if local account names or machine hostnames should not be exposed.
