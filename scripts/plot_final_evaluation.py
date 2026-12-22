#!/usr/bin/env python3
"""Plot the final full-test-set and blocked AoS/SoA benchmark campaigns."""
import argparse
import csv
import json
import math
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

METRICS = ("euclidean", "cosine")
BASE = "_simd_norms_heap_block"
COLORS = ("#2563eb", "#0f766e", "#c2410c", "#9333ea")
PREC_MODES = {
    "sequential" + BASE: "Sequential FP64",
    "openmp" + BASE: "OpenMP FP64",
    "sequential" + BASE + "_float": "Sequential FP32",
    "openmp" + BASE + "_float": "OpenMP FP32",
}
LAYOUT_MODES = {
    "sequential" + BASE: ("AoS", 0),
    "openmp" + BASE: ("AoS", None),
    "sequential" + BASE + "_soa": ("SoA", 0),
    "openmp" + BASE + "_soa": ("SoA", None),
}


def load_campaign(directory, precision):
    meta = json.loads((directory / "metadata.json").read_text(encoding="utf-8"))
    a = meta["arguments"]
    if (meta["status"] != "complete" or not a["focused"]
            or a["precision"] != precision or a["soa"] == precision
            or set(a["metrics"]) != set(METRICS)
            or len(a["counts"]) != 1 or a["schedules"] != ["static"]
            or (precision and len(a["threads"]) != 1)
            or (not precision and len(a["k"]) != 1)):
        raise ValueError(f"Unexpected campaign parameters: {directory}")
    rows = {}
    allowed = PREC_MODES if precision else LAYOUT_MODES
    with (directory / "summary.csv").open(newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            mode, metric = r["mode"], r["metric"]
            k, p = int(r["k"]), int(r["threads_requested"])
            seq = mode.startswith("sequential")
            if (mode not in allowed or metric not in METRICS or k not in a["k"]
                    or int(r["count"]) != a["counts"][0]
                    or int(r["query_block"]) != a["query_block"]
                    or int(r["train_block"]) != a["train_block"]
                    or int(r["n"]) != a["repeats"]
                    or p not in ([1] if seq else a["threads"])
                    or r["schedule"] != ("none" if seq else "static")):
                raise ValueError(f"Unexpected row: {r}")
            key = mode, metric, k, 0 if seq else p
            if key in rows:
                raise ValueError(f"Duplicate row: {key}")
            mean, sd, accuracy = (float(r[x]) for x in ("mean_s", "std_s", "accuracy_percent"))
            if not (all(math.isfinite(x) for x in (mean, sd, accuracy))
                    and mean > 0 and sd >= 0 and 0 <= accuracy <= 100):
                raise ValueError(f"Invalid measurements: {key}")
            rows[key] = (mean, sd, accuracy)
    expected = {(mode, metric, k, p) for mode in allowed for metric in METRICS
                for k in a["k"] for p in ([0] if mode.startswith("sequential") else a["threads"])}
    if set(rows) != expected:
        raise ValueError("Incomplete summary grid")
    for metric in METRICS:
        for k in a["k"]:
            if len({v[2] for key, v in rows.items() if key[1:3] == (metric, k)}) != 1:
                raise ValueError("Accuracy differs across variants; inspect raw results")
    return meta, rows


def subtitle(a):
    return (f"MNIST · {a['counts'][0]:,} queries · blocks {a['query_block']} × "
            f"{a['train_block']} · static · {a['repeats']} measured repetitions")


def setup(title, a, panels=1, figsize=None):
    fig, axes = plt.subplots(1, panels, figsize=figsize or (10.4, 5.1),
                             squeeze=False, sharey=panels > 1)
    fig.suptitle(title, fontweight="bold", fontsize=16, y=0.98)
    fig.text(0.5, 0.90, subtitle(a), ha="center", color="#64748b", fontsize=9)
    fig.subplots_adjust(left=0.10, right=0.98, bottom=0.20, top=0.80, wspace=0.16)
    for ax in axes[0]:
        ax.grid(axis="y", alpha=0.20)
        ax.set_axisbelow(True)
        ax.spines[["top", "right"]].set_visible(False)
    return fig, axes[0]


def save(fig, out, stem):
    for suffix in ("png", "pdf"):
        fig.savefig(out / f"{stem}.{suffix}", bbox_inches="tight", dpi=220)
    plt.close(fig)


def legend(fig, ax, ncol):
    handles, labels = ax.get_legend_handles_labels()
    fig.legend(handles, labels, loc="lower center", ncol=ncol, frameon=False,
               bbox_to_anchor=(0.5, 0.015), fontsize=9)


def plot_precision(out, meta, rows):
    a = meta["arguments"]
    ks, p = sorted(a["k"]), a["threads"][0]
    x = np.arange(len(ks))
    seq64, omp64, seq32, omp32 = PREC_MODES
    fig, (ax,) = setup("Full test-set classification accuracy", a, figsize=(7.8, 4.7))
    for j, metric in enumerate(METRICS):
        ys = [rows[seq64, metric, k, 0][2] for k in ks]
        ax.plot(x, ys, color=COLORS[j], marker=("o", "s")[j], lw=1.8,
                label=metric.capitalize())
        for xx, y in zip(x, ys):
            ax.annotate(f"{y:.2f}%", (xx, y), xytext=(0, 9),
                        textcoords="offset points", ha="center", color=COLORS[j], fontsize=9)
    values = [v[2] for v in rows.values()]
    ax.set_ylim(min(values) - 0.25, min(100, max(values) + 0.30))
    ax.set_xticks(x, ks)
    ax.set_xlabel("Number of neighbors (k)")
    ax.set_ylabel("Accuracy (%) — zoomed axis")
    ax.set_xlim(-0.4, len(ks)-0.6)
    legend(fig, ax, 2)
    save(fig, out, "full_accuracy")

    fig, axes = setup(f"Full test-set classification time ({p} OpenMP threads)", a, panels=2)
    for ax, metric in zip(axes, METRICS):
        ax.set_title(metric.capitalize(), fontweight="semibold")
        for j, (mode, label) in enumerate(PREC_MODES.items()):
            vs = [rows[mode, metric, k, 0 if mode.startswith("sequential") else p] for k in ks]
            ax.bar(x+(j-1.5)*0.20, [v[0] for v in vs], width=0.19,
                   yerr=[v[1] for v in vs], capsize=2, label=label, color=COLORS[j])
        ax.set_xticks(x, ks)
        ax.set_xlabel("Number of neighbors (k)")
    axes[0].set_ylabel("Mean ± sample SD (s)")
    legend(fig, axes[0], 4)
    save(fig, out, "full_times")

    fig, axes = setup(f"Full test-set parallel speedup ({p} OpenMP threads)", a, panels=2)
    for ax, metric in zip(axes, METRICS):
        ax.set_title(metric.capitalize(), fontweight="semibold")
        for j, (seq, omp, label) in enumerate(((seq64, omp64, "FP64"), (seq32, omp32, "FP32"))):
            ys = [rows[seq, metric, k, 0][0]/rows[omp, metric, k, p][0] for k in ks]
            bars = ax.bar(x+(j-0.5)*0.32, ys, width=0.30, color=COLORS[j], label=label)
            ax.bar_label(bars, fmt="%.2f×", padding=3, fontsize=9)
        ax.set_xticks(x, ks)
        ax.set_xlabel("Number of neighbors (k)")
        ax.axhline(p, color="#94a3b8", linestyle="--", label="Ideal", lw=1.2)
        ax.set_ylim(0, p*1.08)
    axes[0].set_ylabel("Same-variant sequential / OpenMP (×)")
    legend(fig, axes[0], 3)
    save(fig, out, "full_speedup")


def plot_layout(out, meta, rows):
    a = meta["arguments"]
    ps, k = [0]+sorted(a["threads"]), a["k"][0]
    x = np.arange(len(ps))
    def row(layout, metric, p):
        mode = ("sequential" if p == 0 else "openmp")+BASE+("_soa" if layout == "SoA" else "")
        return rows[mode, metric, k, p]
    fig, axes = setup(f"Blocked FP64 layout comparison (k={k})", a, panels=2)
    for ax, metric in zip(axes, METRICS):
        ax.set_title(metric.capitalize(), fontweight="semibold")
        for j, layout in enumerate(("AoS", "SoA")):
            vs = [row(layout, metric, p) for p in ps]
            ax.bar(x+(j-0.5)*0.34, [v[0] for v in vs], width=0.32,
                   yerr=[v[1] for v in vs], capsize=3, label=layout, color=COLORS[j])
        ax.set_xticks(x, ["Seq."]+[str(p) for p in ps[1:]])
        ax.set_xlabel("Execution mode / requested OpenMP threads")
    axes[0].set_ylabel("Mean ± sample SD (s)")
    legend(fig, axes[0], 2)
    save(fig, out, "soa_times")

    fig, (ax,) = setup(f"SoA speedup relative to matched AoS (k={k})", a, figsize=(8.8, 5.0))
    for j, metric in enumerate(METRICS):
        ys = [row("AoS", metric, p)[0]/row("SoA", metric, p)[0] for p in ps]
        bars = ax.bar(x+(j-0.5)*0.34, ys, width=0.32, color=COLORS[j], label=metric.capitalize())
        for bar, y in zip(bars, ys):
            near_reference = 0.90 <= y < 1.0
            ax.annotate(f"{y:.2f}×", (bar.get_x()+bar.get_width()/2, y),
                        xytext=(0, -4 if near_reference else 3),
                        textcoords="offset points", ha="center",
                        va="top" if near_reference else "bottom",
                        color="white" if near_reference else "#0f172a", fontsize=9)
    ax.axhline(1, color="#94a3b8", linestyle="--", label="AoS reference", lw=1.2)
    ax.set_ylim(0, max(1.0, max(row("AoS", m, p)[0]/row("SoA", m, p)[0]
                              for m in METRICS for p in ps))*1.18)
    ax.set_xticks(x, ["Seq."]+[str(p) for p in ps[1:]])
    ax.set_xlabel("Execution mode / requested OpenMP threads")
    ax.set_ylabel("Matched AoS / SoA time (×)")
    legend(fig, ax, 3)
    save(fig, out, "soa_speedup")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("precision_campaign", type=Path)
    parser.add_argument("soa_campaign", type=Path)
    parser.add_argument("--output", type=Path, default=Path("figures/final_evaluation"))
    args = parser.parse_args()
    precision, a = load_campaign(args.precision_campaign, True)
    soa, b = load_campaign(args.soa_campaign, False)
    if precision["dataset_sha256"] != soa["dataset_sha256"]:
        raise ValueError("Dataset hashes differ")
    args.output.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 10,
                         "axes.labelcolor": "#334155", "xtick.color": "#334155",
                         "ytick.color": "#334155", "axes.edgecolor": "#94a3b8",
                         "figure.facecolor": "white", "pdf.fonttype": 42})
    plot_precision(args.output, precision, a)
    plot_layout(args.output, soa, b)
    print(f"Generated five figures in PNG and PDF: {args.output}")


if __name__ == "__main__":
    main()
