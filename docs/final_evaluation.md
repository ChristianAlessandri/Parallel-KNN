# Final evaluation: full MNIST and memory layout

## Experimental configuration and validation

- Full-test-set campaign: `precision_20261222T183523_858746Z` (22 December 2026).
- Layout campaign: `soa_20261222T191730_592083Z` (22 December 2026).
- Measured source commit: `be6870f959865126ebe65f37d10eb6bf7ab9174f`. The precision campaign has a clean worktree; the layout campaign lists only the preceding untracked results directory.
- AMD Ryzen 5 7600X (6 physical cores, 12 logical processors), Ubuntu 24.04 WSL2, GCC 13.3.0.
- MNIST: 60,000 training samples, 784 dimensions; first Q test samples. Both Euclidean and cosine metrics.
- Blocked kernels: query block 32, training block 128. Static scheduling, `OMP_PLACES=cores`, `OMP_PROC_BIND=spread`, `OMP_DYNAMIC=false`. SIMD flags `-mno-avx512f -mprefer-vector-width=256`.
- Full test: Q=10,000, k=1,5,10, blocked AoS FP64 versus FP32, sequential versus 12 requested OpenMP threads; 24 groups, 72 measured runs and 24 external warm-ups.
- Layout: Q=1,000, k=5, blocked AoS versus SoA (FP64 accumulation), sequential and 6,8,12 requested OpenMP threads; 16 groups, 80 measured runs and 16 warm-ups.
- Both campaigns completed. All 192 raw rows and logs were checked against timing and correct-count output; summary means, medians, standard deviations, minima and maxima agree with measured raw rows. The MNIST hashes match both campaigns and earlier scaling/scheduling campaigns. All common executable hashes match the respective earlier campaigns.
- Full-test prediction strings match across repeat, warm-up, execution mode and precision within each metric and k, including all 60,000 matched test-case comparisons across six metric/k configurations. SoA runs preserve correct counts; the runner does not emit full prediction strings in this mode.

## Full test-set results

Mean classification seconds (standard deviations are visualized in the figures).

| Metric    |   k | Accuracy | Sequential FP64 | OpenMP FP64 | Sequential FP32 | OpenMP FP32 |
| --------- | --: | -------: | --------------: | ----------: | --------------: | ----------: |
| Euclidean |   1 |   96.91% |         53.0026 |     10.5862 |         37.6300 |      4.5784 |
| Euclidean |   5 |   96.88% |         55.8730 |     10.6192 |         38.0992 |      4.8231 |
| Euclidean |  10 |   96.65% |         53.0189 |     10.7352 |         38.5491 |      5.0570 |
| Cosine    |   1 |   97.23% |         51.8269 |      9.1433 |         38.4927 |      4.7322 |
| Cosine    |   5 |   97.30% |         51.2778 |      8.9634 |         38.7456 |      4.8578 |
| Cosine    |  10 |   97.08% |         51.9611 |      8.9163 |         39.7299 |      4.8300 |

Parallel speedup is the same-variant sequential mean divided by its OpenMP mean. Precision speedup is the matching FP64 mean divided by its FP32 mean. These are not overall speedups versus the original scalar implementation.

| Metric    |   k | Parallel FP64 | Parallel FP32 | FP32 sequential gain | FP32 OpenMP gain | FP32/64 label disagreements |
| --------- | --: | ------------: | ------------: | -------------------: | ---------------: | --------------------------: |
| Euclidean |   1 |         5.01× |         8.22× |                1.41× |            2.31× |                     0/10000 |
| Euclidean |   5 |         5.26× |         7.90× |                1.47× |            2.20× |                     0/10000 |
| Euclidean |  10 |         4.94× |         7.62× |                1.38× |            2.12× |                     0/10000 |
| Cosine    |   1 |         5.67× |         8.13× |                1.35× |            1.93× |                     0/10000 |
| Cosine    |   5 |         5.72× |         7.98× |                1.32× |            1.85× |                     0/10000 |
| Cosine    |  10 |         5.83× |         8.23× |                1.31× |            1.85× |                     0/10000 |

### Interpretation

- Cosine is more accurate for each evaluated k. Cosine k=5 yields the highest observed test accuracy (97.30%, 9,730 correct), 42 more correct classifications than Euclidean at k=5. This is a descriptive comparison of test-set results, not a held-out hyperparameter selection procedure.
- The exhaustive search performs 600 million distance evaluations for every full-test run, each with 784 components. Changing k from 1 to 10 affects heap maintenance and voting but not the number of distance evaluations. Times vary modestly across these k values, and small differences should not be overinterpreted. The largest sample coefficient of variation is approximately 13.3% for Euclidean FP32 k=10 OpenMP.
- FP32 gives a substantial performance advantage with no observed change in predicted labels for these six configurations. This variant uses single-precision accumulation in selected hot loops; FP64 is still the optimized reference. Same labels do not imply identical distances, neighbor sets or correctness for all possible inputs.
- The highest parallel speedup in this campaign is 8.23× (Cosine FP32, k=10). The lowest measured mean is 4.5784 s (Euclidean FP32, k=1). The best observed test accuracy is 97.30% (Cosine, k=5), achieved with a mean classification time of 4.8578 s in OpenMP FP32.

## Final AoS vs SoA comparison

Mean classification seconds, with matched AoS / SoA speedup (greater than 1 favors SoA).

| Metric    | Execution  | AoS (s) | SoA (s) | AoS / SoA |
| --------- | ---------- | ------: | ------: | --------: |
| Euclidean | sequential |  5.3616 |  6.2591 |    0.857× |
| Euclidean | OpenMP 6   |  1.3613 |  1.8933 |    0.719× |
| Euclidean | OpenMP 8   |  1.0807 |  1.5835 |    0.682× |
| Euclidean | OpenMP 12  |  1.0716 |  1.6321 |    0.657× |
| Cosine    | sequential |  5.2428 |  4.4521 |    1.178× |
| Cosine    | OpenMP 6   |  1.2826 |  1.3500 |    0.950× |
| Cosine    | OpenMP 8   |  1.0180 |  1.1376 |    0.895× |
| Cosine    | OpenMP 12  |  0.9201 |  1.1903 |    0.773× |

All eight Euclidean layout/mode combinations share accuracy 96.10%; all eight cosine combinations share accuracy 97.10%. Equal accuracy is not proof of identical predictions. The runner does not retain per-query labels without `--precision`.

AoS wins all six parallel comparisons and Euclidean sequential. SoA wins cosine sequential (1.178×, about 15.1% lower time). At 12 threads, SoA requires approximately 52.3% more Euclidean time and 29.4% more cosine time than matched AoS. This supports retaining blocked AoS as the optimized reference and SoA as an experimental alternative on this machine. The AoS loops vectorize over vector components, while SoA reorganizes the training representation and vectorizes over candidates. Differences in SIMD reductions, locality, memory traffic and shared resources may explain the measured behavior, but the experiment does not isolate those mechanisms. The maximum sample coefficient of variation in this campaign is about 11.8% (Euclidean SoA OpenMP 6); small differences are not evidence of statistical significance.

## Reproducing the figures

Each chart is available in PNG and PDF:

- [Accuracy across k](../figures/final_evaluation/full_accuracy.pdf)
- [Full-test classification times](../figures/final_evaluation/full_times.pdf)
- [Full-test parallel speedup](../figures/final_evaluation/full_speedup.pdf)
- [AoS vs SoA classification times](../figures/final_evaluation/soa_times.pdf)
- [SoA speedup relative to AoS](../figures/final_evaluation/soa_speedup.pdf)

From the repository root, using Python 3 and matplotlib:

```bash
python3 scripts/plot_final_evaluation.py \
    results/final/04_k_full/precision_20261222T183523_858746Z \
    results/final/05_soa_final/soa_20261222T191730_592083Z \
    --output figures/final_evaluation
```

The plotting script expects completed focused campaigns with both metrics, matching dataset hashes, static scheduling, a single query count in each campaign, one OpenMP thread count for the precision campaign and one k for the layout campaign. It validates metadata and summary grids; the original logs and raw measurements remain authoritative. Ratios compare matched rows within the same campaign. Reported speedups concern classifier timing, not whole-process wall-clock time, and should not be generalized to other hardware or workload configurations.
