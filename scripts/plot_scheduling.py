#!/usr/bin/env python3
"""Plot a completed focused blocked-AoS precision scheduling campaign."""

import argparse
import csv
import json
import math
import statistics
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import TwoSlopeNorm

METRICS = ("euclidean", "cosine")
PRECISIONS = ("FP64", "FP32")
MODES = {
    "openmp_simd_norms_heap_block": "FP64",
    "openmp_simd_norms_heap_block_float": "FP32",
}


def load_campaign(directory):
    meta = json.loads((directory / "metadata.json").read_text(encoding="utf-8"))
    settings = meta["arguments"]
    if meta.get("status") != "complete":
        raise ValueError("Campaign must be complete")
    if not settings.get("precision") or not settings.get("focused") or settings.get("soa"):
        raise ValueError("Expected a focused AoS precision campaign")
    if len(settings["k"]) != 1 or len(settings["counts"]) != 1:
        raise ValueError("Expected one k and one query count")
    schedules = settings["schedules"]
    threads = sorted(settings["threads"])
    if "static" not in schedules or len(schedules) != len(set(schedules)):
        raise ValueError("Expected distinct schedules including static")
    if set(settings["metrics"]) != set(METRICS):
        raise ValueError("Expected Euclidean and cosine")
    rows = {}
    sequential = set()
    with (directory / "summary.csv").open(newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            mode = r["mode"]
            p = int(r["threads_requested"])
            if (int(r["k"]) != settings["k"][0] or int(r["count"]) != settings["counts"][0]
                    or int(r["n"]) != settings["repeats"]
                    or int(r["query_block"]) != settings["query_block"]
                    or int(r["train_block"]) != settings["train_block"]):
                raise ValueError(f"Unexpected parameter in row: {r}")
            if mode.startswith("sequential"):
                if p != 1 or r["schedule"] != "none":
                    raise ValueError("Invalid sequential row")
                key = (r["metric"], mode.replace("sequential", "openmp", 1))
                if key in sequential:
                    raise ValueError(f"Duplicate sequential row {key}")
                sequential.add(key)
                continue
            if mode not in MODES:
                raise ValueError(f"Unexpected mode: {mode}")
            key = (MODES[mode], r["metric"], p, r["schedule"])
            if key in rows:
                raise ValueError(f"Duplicate group: {key}")
            mean = float(r["mean_s"])
            sd = float(r["std_s"]) if r["std_s"] else 0.0
            median = float(r["median_s"])
            if not all(math.isfinite(x) for x in (mean, sd, median)) or mean <= 0 or median <= 0 or sd < 0:
                raise ValueError(f"Invalid timing: {key}")
            rows[key] = (mean, sd, median)
    expected = {(precision, metric, p, s)
                for precision in PRECISIONS for metric in METRICS
                for p in threads for s in schedules}
    if set(rows) != expected or sequential != {(m, mode) for m in METRICS for mode in MODES}:
        raise ValueError("Unexpected or incomplete campaign grid")
    return settings, schedules, threads, rows


def save(fig, output, stem):
    for suffix in ("png", "pdf"):
        fig.savefig(output / f"{stem}.{suffix}", dpi=220, bbox_inches="tight")
    plt.close(fig)


def note(settings):
    return (f"MNIST · {settings['counts'][0]:,} queries · k={settings['k'][0]} · "
            f"blocks {settings['query_block']} × {settings['train_block']} · "
            f"{settings['repeats']} measured repetitions")


def heading(fig, title, settings):
    fig.suptitle(title, y=0.99, fontweight="bold", fontsize=16)
    fig.text(0.5, 0.92, note(settings), ha="center", color="#64748b", fontsize=9)


def plot_times(output, settings, schedules, threads, rows):
    fig, axes = plt.subplots(2, 2, figsize=(11.7, 7.7), sharex=True, sharey="row")
    heading(fig, "OpenMP scheduling: classification time", settings)
    fig.subplots_adjust(left=0.085, right=0.98, bottom=0.15, top=0.86, wspace=0.17, hspace=0.34)
    colors = ("#2563eb", "#0f766e", "#c2410c", "#9333ea", "#475569", "#a16207")
    width = 0.8 / len(threads)
    for i, precision in enumerate(PRECISIONS):
        for j, metric in enumerate(METRICS):
            ax = axes[i, j]
            for t, p in enumerate(threads):
                data = [rows[precision, metric, p, s] for s in schedules]
                x = [k + (t - (len(threads) - 1) / 2) * width for k in range(len(schedules))]
                ax.bar(x, [v[0] for v in data], width=width * 0.93, yerr=[v[1] for v in data],
                       color=colors[t % len(colors)], capsize=2, label=f"{p} threads",
                       error_kw={"elinewidth": 0.8, "capthick": 0.8})
            ax.set_title(f"{metric.capitalize()} · {precision}", fontweight="semibold")
            ax.set_xticks(range(len(schedules)), schedules, rotation=23, ha="right")
            ax.set_ylim(bottom=0)
            ax.grid(axis="y", alpha=0.22, linewidth=0.7)
            ax.spines[["top", "right"]].set_visible(False)
            if j == 0:
                ax.set_ylabel("Mean ± sample SD (s)")
    handles, labels = axes[0, 0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=len(threads), frameon=False,
               bbox_to_anchor=(0.5, 0.015))
    save(fig, output, "scheduling_times")


def plot_relative(output, settings, schedules, threads, rows):
    fig, axes = plt.subplots(2, 2, figsize=(11.7, 7.3))
    heading(fig, "Scheduling speedup relative to static", settings)
    fig.subplots_adjust(left=0.095, right=0.84, bottom=0.12, top=0.86, wspace=0.25, hspace=0.55)
    ratios = {(prec, met, p, s): rows[prec, met, p, "static"][0] / value[0]
              for (prec, met, p, s), value in rows.items()}
    distance = max(abs(v - 1) for v in ratios.values())
    distance = max(distance, 0.05)
    norm = TwoSlopeNorm(vmin=1 - distance, vcenter=1, vmax=1 + distance)
    cmap = plt.get_cmap("RdBu")
    for i, precision in enumerate(PRECISIONS):
        for j, metric in enumerate(METRICS):
            ax = axes[i, j]
            mat = [[ratios[precision, metric, p, s] for s in schedules] for p in threads]
            im = ax.imshow(mat, cmap=cmap, norm=norm, aspect="auto")
            ax.set_title(f"{metric.capitalize()} · {precision}", fontweight="semibold")
            ax.set_xticks(range(len(schedules)), schedules, rotation=35, ha="right", fontsize=9)
            ax.set_yticks(range(len(threads)), [str(p) for p in threads])
            if j == 0:
                ax.set_ylabel("Requested threads")
            for r, line in enumerate(mat):
                for c, value in enumerate(line):
                    color = "white" if abs(value - 1) > 0.65 * distance else "#172033"
                    ax.text(c, r, f"{value:.2f}×", ha="center", va="center",
                            color=color, fontsize=9, fontweight="medium")
            ax.tick_params(length=0)
            for s in ax.spines.values():
                s.set_visible(False)
    cax = fig.add_axes([0.89, 0.22, 0.017, 0.56])
    colorbar = fig.colorbar(im, cax=cax)
    colorbar.set_label("Static mean / schedule mean (×)")
    save(fig, output, "scheduling_speedup")
    return ratios


def plot_aggregate(output, settings, schedules, threads, ratios):
    result = {}
    for s in schedules:
        vals = [v for k, v in ratios.items() if k[-1] == s]
        result[s] = statistics.geometric_mean(vals)
    order = sorted(schedules, key=lambda s: result[s])
    fig, ax = plt.subplots(figsize=(8, 4.7))
    heading(fig, "Aggregate scheduling speedup", settings)
    fig.subplots_adjust(left=0.20, right=0.94, top=0.79, bottom=0.19)
    values = [result[s] for s in order]
    bars = ax.barh(order, values, height=0.62,
                   color=["#0f766e" if v > 1 else "#64748b" if v == 1 else "#b45309" for v in values])
    ax.axvline(1, color="#475569", linestyle="--", linewidth=1.1)
    for bar, value in zip(bars, values):
        y = bar.get_y() + bar.get_height() / 2
        if value < 1:
            ax.text(value - 0.015, y, f"{value:.3f}×", ha="right", va="center", color="white", fontsize=9)
        else:
            ax.text(value + 0.015, y, f"{value:.3f}×", ha="left", va="center", fontsize=9)
    ax.set_xlim(0, max(1.18, max(values) * 1.15))
    ax.set_xlabel(f"Geometric mean of ratios across {len(PRECISIONS) * len(METRICS) * len(threads)} matched cases (×)")
    ax.grid(axis="x", alpha=0.22, linewidth=0.7)
    ax.spines[["top", "right"]].set_visible(False)
    save(fig, output, "scheduling_aggregate")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campaign", type=Path, help="directory with metadata.json and summary.csv")
    parser.add_argument("--output", type=Path, help="default: campaign/figures")
    args = parser.parse_args()
    settings, schedules, threads, rows = load_campaign(args.campaign)
    output = args.output or args.campaign / "figures"
    output.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({
        "font.family": "DejaVu Sans", "font.size": 10, "axes.labelcolor": "#334155",
        "axes.edgecolor": "#94a3b8", "xtick.color": "#334155", "ytick.color": "#334155",
        "figure.facecolor": "white", "pdf.fonttype": 42,
    })
    plot_times(output, settings, schedules, threads, rows)
    ratios = plot_relative(output, settings, schedules, threads, rows)
    plot_aggregate(output, settings, schedules, threads, ratios)
    print(f"Generated three scheduling figures in PNG and PDF: {output}")


if __name__ == "__main__":
    main()
