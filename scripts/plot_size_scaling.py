#!/usr/bin/env python3
"""Plot strong scaling, query-size scaling, and weak scaling from one campaign."""

import argparse
import csv
import json
import math
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import PercentFormatter

METRICS = ("euclidean", "cosine")
PRECISIONS = ("FP64", "FP32")
MODES = {
    "sequential_simd_norms_heap_block": ("FP64", "sequential"),
    "openmp_simd_norms_heap_block": ("FP64", "openmp"),
    "sequential_simd_norms_heap_block_float": ("FP32", "sequential"),
    "openmp_simd_norms_heap_block_float": ("FP32", "openmp"),
}
COLORS = ("#475569", "#2563eb", "#a16207", "#9333ea", "#0f766e", "#c2410c")
MARKERS = ("o", "s", "^", "D", "P", "X")


def load_campaign(directory, queries_per_thread):
    meta = json.loads((directory / "metadata.json").read_text(encoding="utf-8"))
    settings = meta["arguments"]
    if meta.get("status") != "complete":
        raise ValueError("Campaign must be complete")
    if not settings.get("precision") or not settings.get("focused") or settings.get("soa"):
        raise ValueError("Expected a complete focused blocked AoS precision campaign")
    if len(settings["k"]) != 1 or settings["schedules"] != ["static"]:
        raise ValueError("Expected one k and static scheduling")
    if set(settings["metrics"]) != set(METRICS):
        raise ValueError("Expected both distance metrics")
    counts = sorted(settings["counts"])
    threads = sorted(settings["threads"])
    if 1 not in threads or queries_per_thread <= 0 or any(p * queries_per_thread not in counts for p in threads):
        raise ValueError("Missing complete weak-scaling diagonal")
    rows = {}
    with (directory / "summary.csv").open(newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            if r["mode"] not in MODES:
                raise ValueError(f"Unexpected mode {r['mode']}")
            precision, execution = MODES[r["mode"]]
            p = int(r["threads_requested"])
            q = int(r["count"])
            if (int(r["k"]) != settings["k"][0] or int(r["n"]) != settings["repeats"]
                    or int(r["query_block"]) != settings["query_block"]
                    or int(r["train_block"]) != settings["train_block"]
                    or r["schedule"] != ("none" if execution == "sequential" else "static")
                    or (execution == "sequential" and p != 1)):
                raise ValueError(f"Unexpected parameters: {r}")
            key = (precision, r["metric"], q, 0 if execution == "sequential" else p)
            if key in rows:
                raise ValueError(f"Duplicate row: {key}")
            mean = float(r["mean_s"])
            sd = float(r["std_s"]) if r["std_s"] else 0.0
            median = float(r["median_s"])
            if not all(math.isfinite(x) for x in (mean, sd, median)) or mean <= 0 or sd < 0 or median <= 0:
                raise ValueError(f"Invalid timing: {key}")
            rows[key] = (mean, sd, median)
    expected = {(precision, metric, q, p)
                for precision in PRECISIONS for metric in METRICS
                for q in counts for p in [0] + threads}
    if set(rows) != expected:
        raise ValueError("Unexpected or incomplete size/thread grid")
    return settings, counts, threads, rows


def save(fig, output, stem):
    for suffix in ("png", "pdf"):
        fig.savefig(output / f"{stem}.{suffix}", dpi=220, bbox_inches="tight")
    plt.close(fig)


def note(settings):
    return (f"MNIST · k={settings['k'][0]} · static · blocks "
            f"{settings['query_block']} × {settings['train_block']} · "
            f"{settings['repeats']} measured repetitions")


def heading(fig, title, subtitle):
    fig.suptitle(title, y=0.99, fontweight="bold", fontsize=16)
    fig.text(0.5, 0.91, subtitle, ha="center", color="#64748b", fontsize=9)


def style(ax):
    ax.grid(axis="y", alpha=0.22, linewidth=0.7)
    ax.spines[["top", "right"]].set_visible(False)


def multi_panel(title, settings, xlabel, ylabel):
    fig, axes = plt.subplots(2, 2, figsize=(11.2, 7.6), sharex=True, sharey=True)
    heading(fig, title, note(settings))
    fig.subplots_adjust(left=0.10, right=0.98, bottom=0.16, top=0.85, wspace=0.13, hspace=0.29)
    for i, precision in enumerate(PRECISIONS):
        for j, metric in enumerate(METRICS):
            ax = axes[i, j]
            ax.set_title(f"{metric.capitalize()} · {precision}", fontweight="semibold")
            if i == 1:
                ax.set_xlabel(xlabel)
            if j == 0:
                ax.set_ylabel(ylabel)
            style(ax)
    return fig, axes


def plot_strong(output, settings, counts, threads, rows):
    fig, axes = multi_panel("Strong scaling across query sizes", settings,
                            "Requested OpenMP threads", "Same-variant sequential / OpenMP (×)")
    for i, precision in enumerate(PRECISIONS):
        for j, metric in enumerate(METRICS):
            ax = axes[i, j]
            for a, q in enumerate(counts):
                seq = rows[precision, metric, q, 0][0]
                speedups = [seq / rows[precision, metric, q, p][0] for p in threads]
                ax.plot(threads, speedups, color=COLORS[a % len(COLORS)],
                        marker=MARKERS[a % len(MARKERS)], label=f"{q:,} queries",
                        linewidth=1.6, markersize=4.5)
            ax.plot(threads, threads, linestyle="--", color="#94a3b8", linewidth=1.2, label="Ideal")
            ax.set_xticks(threads)
            ax.set_ylim(bottom=0)
    handles, labels = axes[0, 0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=4, frameon=False,
               bbox_to_anchor=(0.5, 0.015), fontsize=9)
    save(fig, output, "strong_scaling_by_size")


def plot_size(output, settings, counts, threads, rows):
    fig, axes = multi_panel("Classification time versus query count", settings,
                            "Number of test queries", "Mean ± sample SD (s, log scale)")
    for i, precision in enumerate(PRECISIONS):
        for j, metric in enumerate(METRICS):
            ax = axes[i, j]
            for a, p in enumerate(threads):
                data = [rows[precision, metric, q, p] for q in counts]
                ax.errorbar(counts, [v[0] for v in data], yerr=[v[1] for v in data],
                            color=COLORS[a % len(COLORS)], marker=MARKERS[a % len(MARKERS)],
                            label=f"{p} threads", capsize=2, linewidth=1.6, markersize=4)
            ax.set_yscale("log")
            ax.set_xticks(counts)
            ax.tick_params(axis="x", labelrotation=25)
    handles, labels = axes[0, 0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=3, frameon=False,
               bbox_to_anchor=(0.5, 0.005), fontsize=9)
    fig.subplots_adjust(bottom=0.20)
    save(fig, output, "time_by_size")


def plot_weak(output, settings, threads, rows, per_thread):
    for kind in ("time", "efficiency"):
        fig, ax = plt.subplots(figsize=(8.5, 5.2))
        heading(fig, "Weak scaling: " + ("classification time" if kind == "time" else "efficiency"),
                note(settings) + f" · {per_thread} queries per thread")
        fig.subplots_adjust(left=0.12, right=0.97, bottom=0.20, top=0.80)
        for i, precision in enumerate(PRECISIONS):
            for j, metric in enumerate(METRICS):
                color = ("#0f766e", "#2563eb", "#c2410c", "#9333ea")[i * 2 + j]
                marker = ("o", "s", "^", "D")[i * 2 + j]
                label = f"{metric.capitalize()} {precision}"
                series = [rows[precision, metric, p * per_thread, p] for p in threads]
                if kind == "time":
                    ax.errorbar(threads, [t[0] for t in series], yerr=[t[1] for t in series],
                                label=label, color=color, marker=marker, capsize=3, linewidth=1.7)
                else:
                    ref = rows[precision, metric, per_thread, 1][0]
                    ax.plot(threads, [100 * ref / t[0] for t in series],
                            color=color, marker=marker, label=label, linewidth=1.7)
        if kind == "efficiency":
            ax.axhline(100, linestyle="--", color="#94a3b8", label="Ideal", linewidth=1.1)
            ax.set_ylabel("Weak efficiency: T(1) / T(p)")
            ax.yaxis.set_major_formatter(PercentFormatter(100))
        else:
            ax.set_ylabel("Mean ± sample SD (s)")
        ax.set_ylim(bottom=0)
        ax.set_xticks(threads)
        ax.set_xlabel("Requested OpenMP threads")
        style(ax)
        h, l = ax.get_legend_handles_labels()
        fig.legend(h, l, loc="lower center", ncol=3, frameon=False,
                   bbox_to_anchor=(0.5, 0.005), fontsize=9)
        save(fig, output, f"weak_scaling_{kind}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campaign", type=Path, help="directory with metadata.json and summary.csv")
    parser.add_argument("--queries-per-thread", type=int, default=128)
    parser.add_argument("--output", type=Path, help="default: campaign/figures")
    args = parser.parse_args()
    settings, counts, threads, rows = load_campaign(args.campaign, args.queries_per_thread)
    output = args.output or args.campaign / "figures"
    output.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({
        "font.family": "DejaVu Sans", "font.size": 10, "axes.labelcolor": "#334155",
        "axes.edgecolor": "#94a3b8", "xtick.color": "#334155", "ytick.color": "#334155",
        "figure.facecolor": "white", "pdf.fonttype": 42,
    })
    plot_strong(output, settings, counts, threads, rows)
    plot_size(output, settings, counts, threads, rows)
    plot_weak(output, settings, threads, rows, args.queries_per_thread)
    print(f"Generated four size-scaling figures in PNG and PDF: {output}")


if __name__ == "__main__":
    main()
