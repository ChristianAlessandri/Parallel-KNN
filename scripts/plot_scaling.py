#!/usr/bin/env python3
"""Generate publication-ready strong-scaling plots from one completed AoS campaign.

Requires matplotlib. Example:
    python3 scripts/plot_scaling.py results/final/01_strong_scaling/precision_TIMESTAMP \
        --output figures/strong_scaling
"""
import argparse
import csv
import json
import math
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

STAGES = [
    ("", "Scalar", "#475569", "o"),
    ("_simd", "SIMD", "#2563eb", "s"),
    ("_simd_norms", "SIMD + norms", "#a16207", "^"),
    ("_simd_norms_heap", "SIMD + norms + heap", "#9333ea", "D"),
    ("_simd_norms_heap_block", "Blocked AoS FP64", "#0f766e", "P"),
    ("_simd_norms_heap_block_float", "Blocked AoS FP32", "#c2410c", "X"),
]
METRICS = ("euclidean", "cosine")


def load_campaign(directory):
    meta = json.loads((directory / "metadata.json").read_text(encoding="utf-8"))
    if meta.get("status") != "complete":
        raise ValueError("Campaign must be complete")
    args = meta["arguments"]
    if not args.get("precision") or args.get("focused") or args.get("soa"):
        raise ValueError("Expected a complete, non-focused --precision AoS campaign")
    if len(args["k"]) != 1 or len(args["counts"]) != 1 or args["schedules"] != ["static"]:
        raise ValueError("Expected a single k, count, and static schedule")
    if set(args["metrics"]) != set(METRICS):
        raise ValueError("Expected both Euclidean and cosine")
    threads = sorted(args["threads"])
    if not threads or len(threads) != len(set(threads)) or min(threads) < 1:
        raise ValueError("Invalid thread grid")
    rows = {}
    with (directory / "summary.csv").open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            metric, mode, p = row["metric"], row["mode"], int(row["threads_requested"])
            key = (metric, mode, p)
            if key in rows:
                raise ValueError(f"Duplicate measurement group: {key}")
            if (int(row["k"]) != args["k"][0] or int(row["count"]) != args["counts"][0]
                    or row["schedule"] != ("none" if mode.startswith("sequential") else "static")
                    or int(row["n"]) != args["repeats"]):
                raise ValueError(f"Unexpected parameters in {key}")
            mean = float(row["mean_s"])
            sd = float(row["std_s"]) if row["std_s"] else 0.0
            if not math.isfinite(mean) or mean <= 0 or not math.isfinite(sd) or sd < 0:
                raise ValueError(f"Invalid timing: {key}")
            rows[key] = (mean, sd)
    expected = {(m, "sequential" + s, 1) for m in METRICS for s, *_ in STAGES}
    expected |= {(m, "openmp" + s, p) for m in METRICS for s, *_ in STAGES for p in threads}
    if set(rows) != expected:
        raise ValueError("Campaign does not contain exactly the expected optimization/thread grid")
    return args, threads, rows


def save(fig, root, name):
    for extension in ("png", "pdf"):
        fig.savefig(root / f"{name}.{extension}", dpi=220, bbox_inches="tight")
    plt.close(fig)


def setup(title, subtitle):
    fig, axes = plt.subplots(1, 2, figsize=(10.5, 5.0), sharex=True)
    fig.suptitle(title, fontweight="bold", fontsize=16, y=0.99)
    fig.text(0.5, 0.905, subtitle, ha="center", color="#64748b", fontsize=9)
    fig.subplots_adjust(left=0.085, right=0.98, bottom=0.24, top=0.81, wspace=0.26)
    for ax, metric in zip(axes, METRICS):
        ax.set_title(metric.capitalize(), fontsize=12, fontweight="semibold")
        ax.set_xlabel("Requested OpenMP threads")
        ax.grid(axis="y", alpha=0.22, linewidth=0.7)
        ax.spines[["top", "right"]].set_visible(False)
    return fig, axes


def make_curve(root, args, threads, rows, kind):
    definitions = {
        "execution_time": ("Classification time", "Mean ± sample SD (s, log scale)", None),
        "overall_speedup": ("Overall speedup", "Scalar sequential / configuration (×)", None),
        "thread_speedup": ("OpenMP strong scaling", "Same-variant sequential / OpenMP (×)", "ideal"),
        "thread_efficiency": ("OpenMP parallel efficiency", "Same-variant speedup / threads (%)", "ideal"),
    }
    title, ylabel, ideal = definitions[kind]
    subtitle = f"MNIST · {args['counts'][0]:,} queries · k={args['k'][0]} · static · {args['repeats']} measured repetitions"
    fig, axes = setup(title, subtitle)
    for ax, metric in zip(axes, METRICS):
        baseline = rows[(metric, "sequential", 1)][0]
        for suffix, label, color, marker in STAGES:
            seq = rows[(metric, "sequential" + suffix, 1)][0]
            vals = [rows[(metric, "openmp" + suffix, p)] for p in threads]
            times = [v[0] for v in vals]
            if kind == "execution_time":
                ax.errorbar(threads, times, yerr=[v[1] for v in vals],
                            color=color, marker=marker, label=label, capsize=2,
                            linewidth=1.65, markersize=5)
            else:
                if kind == "overall_speedup":
                    y = [baseline / t for t in times]
                elif kind == "thread_speedup":
                    y = [seq / t for t in times]
                else:
                    y = [100 * seq / (p * t) for p, t in zip(threads, times)]
                ax.plot(threads, y, color=color, marker=marker,
                        label=label, linewidth=1.7, markersize=5)
        if ideal:
            y = threads if kind == "thread_speedup" else [100] * len(threads)
            ax.plot(threads, y, color="#94a3b8", linestyle="--", label="Ideal", linewidth=1.3)
        ax.set_xticks(threads)
        ax.set_ylabel(ylabel, fontsize=9)
        if kind == "execution_time":
            ax.set_yscale("log")
        else:
            ax.set_ylim(bottom=0)
    # Use common y limits across distance metrics for direct comparison.
    limits = [a.get_ylim() for a in axes]
    for ax in axes:
        ax.set_ylim(min(v[0] for v in limits), max(v[1] for v in limits))
    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=3, frameon=False,
               bbox_to_anchor=(0.5, 0.015), fontsize=9)
    save(fig, root, kind)


def make_incremental(root, args, threads, rows):
    p = max(threads)
    names = ["SIMD", "Norms", "Heap", "Blocking", "FP32"]
    fig, axes = setup(
        "Incremental optimization speedup",
        f"Matching previous stage / current stage · {p} OpenMP threads · "
        f"{args['counts'][0]:,} queries · k={args['k'][0]}",
    )
    fig.subplots_adjust(bottom=0.16)
    for ax, metric in zip(axes, METRICS):
        values = [rows[(metric, "openmp" + s, p)][0] for s, *_ in STAGES]
        ratios = [a / b for a, b in zip(values, values[1:])]
        bars = ax.bar(range(len(names)), ratios,
                      color=["#0f766e" if v >= 1 else "#b45309" for v in ratios], width=0.65)
        ax.axhline(1, linestyle="--", linewidth=1, color="#64748b")
        ax.bar_label(bars, labels=[f"{v:.2f}×" for v in ratios], padding=3, fontsize=9)
        ax.set_xticks(range(len(names)), names)
        ax.set_xlabel("Optimization added")
        ax.set_ylabel("Incremental speedup (×)")
        ax.set_ylim(0, max(2.8, max(ratios) * 1.18))
    upper = max(ax.get_ylim()[1] for ax in axes)
    for ax in axes:
        ax.set_ylim(0, upper)
    save(fig, root, "incremental_speedup")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campaign", type=Path, help="directory with metadata.json and summary.csv")
    parser.add_argument("--output", type=Path, help="output directory (default: campaign/figures)")
    args = parser.parse_args()
    settings, threads, rows = load_campaign(args.campaign)
    output = args.output or args.campaign / "figures"
    output.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({
        "font.family": "DejaVu Sans",
        "font.size": 10,
        "axes.labelcolor": "#334155",
        "axes.edgecolor": "#94a3b8",
        "xtick.color": "#334155",
        "ytick.color": "#334155",
        "figure.facecolor": "white",
        "pdf.fonttype": 42,
    })
    for name in ("execution_time", "overall_speedup", "thread_speedup", "thread_efficiency"):
        make_curve(output, settings, threads, rows, name)
    make_incremental(output, settings, threads, rows)
    print(f"Generated five figures in PNG and PDF: {output}")


if __name__ == "__main__":
    main()
