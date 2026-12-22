# Query-size scaling evaluation

## Experimental configuration

- Campaign: `precision_20261222T171527_279383Z` (22 December 2026).
- Measured source commit: `4c9d38b46181217246252f645bc904034cd10391`; clean worktree.
- MNIST: 60,000 training samples, 784 dimensions, k = 5, first Q test samples.
- Q = 128, 256, 512, 768, 1024, 1536.
- AMD Ryzen 5 7600X (6 physical cores, 12 logical processors), Ubuntu 24.04 WSL2, GCC 13.3.0.
- Sequential and OpenMP blocked AoS FP64, and experimental FP32; blocks 32 × 128.
- Requested OpenMP threads: 1, 2, 4, 6, 8, 12; static scheduling, places=cores, proc_bind=spread.
- SIMD flags: `-mno-avx512f -mprefer-vector-width=256`.
- 168 configuration groups, 840 measured runs, 168 warm-ups; all 1,008 runs complete.
- Summary means, medians and sample standard deviations checked against raw measurements. Within each metric and query count, complete prediction strings agree across precision, serial and OpenMP variants. The strings also agree on shared prefixes across query counts.

## Strong scaling

At each fixed query count Q, define speedup S(p,Q) = T_seq(Q) / T_omp(p,Q) and efficiency S(p,Q) / p, comparing the same precision and metric within this campaign.

Results for Q = 1536, using mean classification time:

| Variant        | Sequential (s) | OpenMP 12 (s) | Speedup | Efficiency |
| -------------- | -------------: | ------------: | ------: | ---------: |
| FP64 Euclidean |         7.7488 |        1.5289 |   5.07× |     42.24% |
| FP64 cosine    |         7.6382 |        1.3256 |   5.76× |     48.02% |
| FP32 Euclidean |         5.6251 |        0.6928 |   8.12× |     67.66% |
| FP32 cosine    |         5.7563 |        0.6786 |   8.48× |     70.69% |

Only ceil(Q/32) query blocks are available as OpenMP loop iterations. At Q = 128 there are four blocks, so no more than four workers can classify them concurrently. At Q = 256 there are eight. At Q = 512 there are sixteen; an even static assignment across twelve workers cannot divide sixteen iterations equally, so some workers must handle two blocks. The scaling curves need not be monotonic: worker imbalance, SMT, host load and timing variability may all contribute. The largest observed sample coefficient of variation is approximately 12.4%, for Euclidean FP64 / Q128 / 8 threads.

## Weak scaling

Keep the training set fixed and increase the query count linearly with requested thread count p: Q = 128p. There are exactly four 32-query blocks per requested worker. Weak efficiency is defined as E_w(p) = T_omp(1,128) / T_omp(p,128p), independently for each metric and precision. This is query-side weak scaling on one shared-memory machine; it is not scaling the training set or node count.

| Threads | Queries | FP64 Euclidean | FP64 cosine | FP32 Euclidean | FP32 cosine |
| ------: | ------: | -------------: | ----------: | -------------: | ----------: |
|       1 |     128 |         100.0% |      100.0% |         100.0% |      100.0% |
|       2 |     256 |          97.6% |       96.9% |          98.7% |       98.6% |
|       4 |     512 |          88.8% |       85.5% |          95.1% |       94.8% |
|       6 |     768 |          74.2% |       76.1% |          89.4% |       90.5% |
|       8 |    1024 |          63.7% |       68.3% |          87.0% |       86.5% |
|      12 |    1536 |          44.6% |       49.3% |          68.6% |       71.3% |

FP32 retains more weak efficiency than FP64 for both distance metrics. Shared execution resources, memory/cache contention, SMT and scheduling overhead may contribute to the decline, but this campaign does not measure counters or establish the individual causes. Requested threads beyond six share physical cores.

## Classification accuracy

|    Q | Euclidean | Cosine |
| ---: | --------: | -----: |
|  128 |    98.44% | 98.44% |
|  256 |    98.05% | 98.05% |
|  512 |    96.68% | 97.66% |
|  768 |    96.35% | 97.27% |
| 1024 |    96.09% | 97.07% |
| 1536 |    95.70% | 96.35% |

Accuracy changes with the selected test prefix, not with execution mode or precision in the observed workload. Agreement does not prove numerical equivalence on arbitrary inputs. Full-test-set validation at multiple k remains a separate experiment.

## Figures and reproduction

- [Strong scaling by query count](../figures/size_scaling/strong_scaling_by_size.pdf): same-variant sequential-to-OpenMP speedup.
- [Classification time versus query count](../figures/size_scaling/time_by_size.pdf): OpenMP means ± sample standard deviations, log time axis.
- [Weak scaling time](../figures/size_scaling/weak_scaling_time.pdf): classification time along Q = 128p.
- [Weak scaling efficiency](../figures/size_scaling/weak_scaling_efficiency.pdf): OpenMP-one-thread baseline, ideal 100% reference.

All charts are provided as PNG and PDF. Generate from the original campaign using Python 3 and matplotlib:

```bash
python3 scripts/plot_size_scaling.py \
    results/final/03_size_scaling/precision_20261222T171527_279383Z \
    --output figures/size_scaling
```

The plotting script expects a complete focused precision campaign with both metrics, one k, static scheduling, and the complete strong/weak scaling grid. It validates metadata and summary timing rows; original logs and raw measurements remain authoritative. Do not mix absolute times from separate benchmark sessions when calculating these ratios.
