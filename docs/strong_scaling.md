# Strong scaling and optimization evaluation (v0.6.0)

## Experiment

- Source campaign: `precision_20261222T153555_584242Z` (22 December 2026).
- Measured source commit: `1378b310a6cc65609690e9f1c841c0c0150a3d9f`.
- MNIST: 60,000 training samples, first 1,000 test samples, 784 dimensions, k = 5.
- AMD Ryzen 5 7600X (6 physical cores, 12 logical processors), Ubuntu 24.04 WSL2, GCC 13.3.0.
- Requested threads: 1, 2, 3, 4, 6, 8, 12; static scheduling; places=cores; proc_bind=spread.
- SIMD flags: `-mno-avx512f -mprefer-vector-width=256`; default blocked configuration: 32 × 128.
- 96 configuration groups; 5 measured repetitions and 1 external warm-up per group.
- All 576 execution logs retained in the original campaign. The 480 measured runs are used for statistics; 96 warm-ups excluded.
- Timed classification includes validation, allocation and preparation inside classifier functions, but excludes dataset I/O, accuracy computation and output.
- Every run produced the same label sequence within each distance metric, including the original scalar and experimental FP32 builds. Accuracy: 96.1% Euclidean, 97.1% cosine. Equality of labels for this workload is not proof of numerical equivalence.

## Main results

At 12 requested threads:

| Metric    | Implementation   | Sequential mean (s) | OpenMP mean (s) | Overall speedup | Same-variant thread speedup | Thread efficiency |
| --------- | ---------------- | ------------------: | --------------: | --------------: | --------------------------: | ----------------: |
| Euclidean | Scalar           |             26.4635 |          3.7092 |           7.13× |                       7.13× |            59.45% |
| Euclidean | Blocked AoS FP64 |              5.0772 |          1.0211 |          25.92× |                       4.97× |            41.43% |
| Euclidean | Blocked AoS FP32 |              3.6796 |          0.5429 |          48.74× |                       6.78× |            56.48% |
| Cosine    | Scalar           |             35.7500 |          3.8542 |           9.28× |                       9.28× |            77.30% |
| Cosine    | Blocked AoS FP64 |              5.0149 |          0.8900 |          40.17× |                       5.63× |            46.96% |
| Cosine    | Blocked AoS FP32 |              3.7591 |          0.4813 |          74.28× |                       7.81× |            65.09% |

Overall speedup uses the scalar sequential mean for the same metric; thread speedup uses the sequential mean of the same optimization level. Efficiency uses the requested thread count, not the physical core count. The FP64 blocked variant is the reference optimized classifier; FP32 remains experimental.

### Interpretation

- SIMD provides a large sequential gain (4.56× Euclidean, 5.26× cosine). In the unblocked SIMD variants, the best measured mean occurs at 8 threads, whereas both blocked variants achieve their lowest mean at 12 threads. The plateau/regression is consistent with shared-resource and memory-bandwidth limitations, but no hardware-counter measurements establish the cause. The reduced arithmetic work in SIMD also changes the denominator of thread speedup.
- Cached norms directly reduce cosine work; for Euclidean no norm precomputation is performed. Small variations in Euclidean timings are not evidence of a benefit from norm caching. Heap reuse is not consistently beneficial by itself.
- At a fixed 12 threads, blocking reduces mean times from 2.3762 to 1.0211 s for Euclidean (2.33×) and from 2.0182 to 0.8900 s for cosine (2.27×). This isolates the incremental gain relative to the preceding heap reuse stage.
- At 12 threads, FP32 further reduces blocked mean times by 1.88× (Euclidean) and 1.85× (cosine). The measured gains are not purely OpenMP speedup.
- Measurement variability deserves attention: Euclidean FP32 has sample coefficients of variation of 35.6% at 8 threads and 22.6% at 12 threads. Means (0.64734 s and 0.54294 s) exceed medians (0.54460 s and 0.49820 s). Keep all valid runs; present their variability and avoid attributing slow runs to a specific cause without evidence. Cosine FP32 at 12 threads is more stable (CV approximately 5.0%). WSL2 host activity, scheduling, cache behavior and frequency changes are possible sources of variability.

## Figures

All plots derive from the same complete campaign. The time plot has a logarithmic y axis and sample standard deviation error bars. Ratio plots use ratios of group means, rather than means of individual ratios. The ideal reference line is shown only in the thread-scaling and efficiency plots, not in the overall-speedup plot.

1. [Classification time](../figures/strong_scaling/execution_time.pdf)
2. [Overall speedup](../figures/strong_scaling/overall_speedup.pdf)
3. [Same-variant OpenMP strong scaling](../figures/strong_scaling/thread_speedup.pdf)
4. [Thread efficiency](../figures/strong_scaling/thread_efficiency.pdf)
5. [Incremental optimization speedup at 12 threads](../figures/strong_scaling/incremental_speedup.pdf)

Reproduce the figures from the root of the repository (Python with matplotlib required):

```bash
python3 scripts/plot_scaling.py \
    results/final/01_strong_scaling/precision_20261222T153555_584242Z \
    --output figures/strong_scaling
```

The plotting script expects a complete non-focused AoS precision campaign with a single k, count, static schedule, both metrics, and the full optimization grid. Separate scripts or extensions will be needed for multi-size and scheduling campaigns. The original raw CSV, metadata and logs remain the authoritative measurement record.
