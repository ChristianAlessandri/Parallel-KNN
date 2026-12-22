#!/usr/bin/env python3
"""Check archived benchmark campaigns without rerunning the classifier."""
import argparse
import csv
import json
import math
import re
import statistics
from collections import Counter, defaultdict
from pathlib import Path

KEYS = ("mode", "metric", "k", "count", "threads_requested", "schedule")
TIME = re.compile(r"^Execution time: ([0-9.eE+\-]+) s\s*$", re.MULTILINE)
CORRECT = re.compile(r"^Correct predictions: (\d+) / (\d+)\s*$", re.MULTILINE)
PREDICTIONS = re.compile(r"^Predictions: ([0-9]+)$", re.MULTILINE)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def close(actual, expected):
    return math.isclose(float(actual), float(expected), rel_tol=1e-8, abs_tol=1e-7)


def key(row):
    return tuple(row[name] for name in KEYS)


def read_csv(path):
    with path.open(newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def verify(folder):
    meta = json.loads((folder / "metadata.json").read_text(encoding="utf-8"))
    require(meta["status"] == "complete", "campaign not complete")
    args = meta["arguments"]
    raw = read_csv(folder / "raw.csv")
    summary = read_csv(folder / "summary.csv")
    require(bool(raw and summary), "empty raw/summary CSV")
    require(bool(meta.get("build", {}).get("output")), "missing build metadata")
    require(meta["build"]["returncode"] == 0, "build did not succeed")
    groups = defaultdict(list)
    orders = set()
    for row in raw:
        order = int(row["order"])
        require(order > 0 and order not in orders, f"invalid run order: {order}")
        orders.add(order)
        t = float(row["time_s"])
        correct, count = int(row["correct"]), int(row["count"])
        require(math.isfinite(t) and t >= 0 and 0 <= correct <= count and count > 0,
                f"invalid measurement: {order}")
        require(close(row["accuracy_percent"], 100 * correct / count),
                f"incorrect accuracy: {order}")
        log = (folder / "logs" / f"{order:04}.txt").read_text(encoding="utf-8")
        timing, counts = TIME.search(log), CORRECT.search(log)
        require(timing and float(timing.group(1)) == t, f"log timing mismatch: {order}")
        require(counts and tuple(map(int, counts.groups())) == (correct, count),
                f"log prediction count mismatch: {order}")
        if args.get("precision"):
            predictions = row.get("predictions", "")
            match = PREDICTIONS.search(log)
            require(len(predictions) == count and match and match.group(1) == predictions,
                    f"log label mismatch: {order}")
        groups[key(row)].append(row)
    require(orders == set(range(1, len(raw) + 1)), "non-contiguous run order")
    require({p.name for p in (folder / "logs").glob("*.txt")} ==
            {f"{i:04}.txt" for i in orders}, "log inventory differs from raw CSV")
    summaries = {key(row): row for row in summary}
    require(len(summaries) == len(summary) and set(summaries) == set(groups),
            "missing or duplicated summary groups")
    total = Counter()
    for config, runs in groups.items():
        phases = Counter(row["phase"] for row in runs)
        expected = {"measurement": int(args["repeats"]), "warmup": int(args["warmups"])}
        require(phases == Counter({k: v for k, v in expected.items() if v}),
                f"run count mismatch: {config}")
        for phase, n in expected.items():
            require(sorted(int(r["repetition"]) for r in runs if r["phase"] == phase)
                    == list(range(1, n + 1)), f"repetition mismatch: {config}")
        total.update(phases)
        measured = [float(r["time_s"]) for r in runs if r["phase"] == "measurement"]
        stats = {"mean_s": statistics.mean(measured), "median_s": statistics.median(measured),
                 "min_s": min(measured), "max_s": max(measured)}
        if len(measured) > 1:
            stats["std_s"] = statistics.stdev(measured)
        s = summaries[config]
        require(int(s["n"]) == len(measured), f"summary n mismatch: {config}")
        for name, value in stats.items():
            require(close(s[name], value), f"summary {name} mismatch: {config}")
        if len(measured) == 1:
            require(s["std_s"] in ("", "0", "0.00000000"), f"unexpected SD: {config}")
        require(all(close(r["accuracy_percent"], s["accuracy_percent"]) for r in runs),
                f"summary accuracy mismatch: {config}")
        if args.get("precision"):
            require(len({r["predictions"] for r in runs}) == 1,
                    f"non-reproducible labels: {config}")
            if config[0].endswith("_float"):
                reference = (config[0][:-len("_float")], *config[1:])
                require(reference in groups, f"missing FP64 reference: {config}")
                disagreement = sum(a != b for a, b in
                                   zip(runs[0]["predictions"], groups[reference][0]["predictions"]))
                require(int(s["prediction_disagreements"]) == disagreement,
                        f"FP32 disagreement mismatch: {config}")
    return len(summary), total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, default=Path("results"))
    args = parser.parse_args()
    campaigns = sorted(args.root.rglob("metadata.json"))
    if not campaigns:
        parser.error(f"no campaigns under {args.root}")
    total, groups, failures = Counter(), 0, 0
    for meta in campaigns:
        try:
            n, phases = verify(meta.parent)
            groups += n
            total.update(phases)
            print(f"[PASS] {meta.parent}: {n} groups, {sum(phases.values())} runs")
        except (ValueError, KeyError, OSError, TypeError) as e:
            failures += 1
            print(f"[FAIL] {meta.parent}: {e}")
    print(f"Campaigns: {len(campaigns)-failures}/{len(campaigns)}; groups: {groups}; "
          f"measurements: {total['measurement']}; warm-ups: {total['warmup']}")
    return int(bool(failures))


if __name__ == "__main__":
    raise SystemExit(main())
