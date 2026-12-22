# OpenMP scheduling evaluation

## Experiment

- Source campaign: `precision_20261222T164914_215233Z` (22 December 2026).
- Measured commit: `612f031e12d30c970db38df20b640cbdbd074012`, tagged `v0.6.0`.
- MNIST: 60,000 training samples, first 1,000 test samples, 784 dimensions, k = 5.
- Blocked AoS FP64 and experimental FP32; blocks 32 × 128.
- AMD Ryzen 5 7600X (6 physical cores, 12 logical processors), Ubuntu 24.04 WSL2, GCC 13.3.0.
- Requested threads: 6, 8, 12; places=cores; proc_bind=spread.
- Schedules: static, static,1, dynamic,1, dynamic,4, guided,1, guided,4.
- SIMD flags: `-mno-avx512f -mprefer-vector-width=256`.
- 76 configuration groups, 380 measured runs, 76 external warm-ups. All 456 runs completed.
- The complete label sequences agree across all implementations and schedules within each metric, including the previous strong-scaling campaign. Accuracy is 96.1% Euclidean and 97.1% cosine for this workload.

## Results

Mean classification seconds at 12 requested threads:

| Schedule  | Euclidean FP64 | Euclidean FP32 | Cosine FP64 | Cosine FP32 |
| --------- | -------------: | -------------: | ----------: | ----------: |
| static    |         1.4432 |         0.7405 |      1.2373 |      0.7290 |
| static,1  |         1.3717 |     **0.6414** |      1.2900 |      0.7240 |
| dynamic,1 |         1.3976 |         0.6610 |  **1.1528** |  **0.6602** |
| dynamic,4 |         1.5934 |         0.7302 |      1.3434 |      0.7873 |
| guided,1  |     **1.3581** |         0.6504 |      1.2549 |      0.7238 |
| guided,4  |         1.5577 |         0.7729 |      1.2699 |      0.7434 |

Matched speedup = mean static time / mean alternative-schedule time, calculated at the same precision, metric, requested thread count, and workload within this campaign.

| Schedule  | FP64 geometric mean | FP32 geometric mean | Combined geometric mean | Cases faster than static |
| --------- | ------------------: | ------------------: | ----------------------: | -----------------------: |
| dynamic,1 |              1.027× |              1.046× |                  1.036× |                    10/12 |
| static,1  |              1.018× |              1.021× |                  1.020× |                     7/12 |
| guided,1  |              0.981× |              1.027× |                  1.003× |                     5/12 |
| static    |              1.000× |              1.000× |                  1.000× |                reference |
| guided,4  |              0.931× |              0.912× |                  0.921× |                     1/12 |
| dynamic,4 |              0.919× |              0.917× |                  0.918× |                     4/12 |

### Interpretation

- Dynamic,1 achieves the best geometric mean of matched speedup ratios but is not best for every configuration. Its modest aggregate advantage (1.036×) is comparable with run-to-run variability. No statistical significance claim is made. Static remains the default/reference schedule for subsequent experiments, preserving consistency with strong scaling.
- With 1,000 queries and a query block of 32, there are only 32 OpenMP loop iterations. Dynamic,4 creates exactly eight chunks; at 12 requested threads, at most eight can process those chunks. At six threads chunk distributions may be imbalanced. Guided,4 also limits scheduling granularity. This is a structural reason why larger chunks may degrade performance; actual runtime also depends on cache sharing, scheduling overhead and worker timing.
- The four common executable SHA-256 hashes and all four MNIST file hashes are identical to the strong-scaling campaign. However, the scheduling campaign's sequential FP64 times are about 24% (Euclidean) and 22% (cosine) higher; static 12-thread results are also slower. Thus the slowdown is not explained by changes in those binaries or dataset. Hardware/host load, clock frequency, thermal and virtualization effects are possible but not independently measured. Compare policies _within_ this campaign rather than combining absolute times across campaigns.

## Figures

- [Scheduling classification times](../figures/scheduling/scheduling_times.pdf): grouped mean and sample standard deviation; panels share the y-axis within each precision row.
- [Normalized scheduling speedup](../figures/scheduling/scheduling_speedup.pdf): ratios to matching static rows, with 1.00× as the reference.
- [Aggregate scheduling speedup](../figures/scheduling/scheduling_aggregate.pdf): geometric mean across 12 matched precision/metric/thread cases per policy.

Regenerate from the original campaign using Python 3 and matplotlib:

```bash
python3 scripts/plot_scheduling.py \
    results/final/02_scheduling/precision_20261222T164914_215233Z \
    --output figures/scheduling
```

This plotting script expects a completed focused blocked-AoS precision campaign containing both metrics, a single k/query count, and a complete schedule/thread grid including static. The original measurements, metadata and logs remain the authoritative source.
