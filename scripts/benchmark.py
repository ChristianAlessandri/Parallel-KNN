#!/usr/bin/env python3
"""Collect scalar and optional SIMD sequential/OpenMP k-NN measurements without external packages."""

import argparse
import csv
from datetime import datetime, timezone
import hashlib
import itertools
import json
import math
import os
from pathlib import Path
import random
import re
import shlex
import statistics
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
BINARIES = {
    'sequential': 'knn_sequential',
    'openmp': 'knn_parallel',
    'sequential_simd': 'knn_simd',
    'openmp_simd': 'knn_parallel_simd',
    'sequential_simd_norms': 'knn_simd_norms',
    'openmp_simd_norms': 'knn_parallel_simd_norms',
    'sequential_simd_norms_heap': 'knn_simd_norms_heap',
    'openmp_simd_norms_heap': 'knn_parallel_simd_norms_heap',
    'sequential_simd_norms_heap_block': 'knn_simd_norms_heap_block',
    'openmp_simd_norms_heap_block': 'knn_parallel_simd_norms_heap_block',
    'sequential_simd_norms_heap_block_soa': 'knn_simd_norms_heap_block_soa',
    'openmp_simd_norms_heap_block_soa': 'knn_parallel_simd_norms_heap_block_soa',
    'sequential_simd_norms_heap_block_float': 'knn_simd_norms_heap_block_float',
    'openmp_simd_norms_heap_block_float': 'knn_parallel_simd_norms_heap_block_float',
}


def positive(value):
    n = int(value)
    if n <= 0:
        raise argparse.ArgumentTypeError('expected a positive integer')
    return n


def parse_args():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--simd', action='store_true', help='include both SIMD variants')
    p.add_argument('--norms', action='store_true', help='include cached cosine norms variants (implies --simd)')
    p.add_argument('--heap', action='store_true', help='include heap reuse variants (implies --norms and --simd; cosine)')
    p.add_argument('--blocking', action='store_true', help='include cache blocking (implies --heap)')
    p.add_argument('--soa', action='store_true', help='include global SoA variants (implies --blocking)')
    p.add_argument('--precision', action='store_true', help='compare experimental float accumulators with blocked double AoS (implies --blocking)')
    p.add_argument('--focused', action='store_true', help='compare only the two optimization levels selected by --precision, --soa or --blocking')
    p.add_argument('--query-block', type=positive, default=16)
    p.add_argument('--train-block', type=positive, default=256)
    p.add_argument('--counts', nargs='+', type=positive, default=[1000])
    p.add_argument('--k', nargs='+', type=positive, default=[5])
    p.add_argument('--metrics', nargs='+', choices=['euclidean', 'cosine'], default=['euclidean'])
    p.add_argument('--threads', nargs='+', type=positive, default=[1, 2, 3, 4, 6, 8, 12])
    p.add_argument('--schedules', nargs='+', default=['static'])
    p.add_argument('--repeats', type=positive, default=5)
    p.add_argument('--warmups', type=int, default=1)
    p.add_argument('--seed', type=int, default=42)
    p.add_argument('--places', default='cores')
    p.add_argument('--proc-bind', choices=['close', 'spread'], default='spread')
    p.add_argument('--output', type=Path, default=ROOT / 'results')
    a = p.parse_args()
    if a.precision and a.soa:
        p.error('--precision and --soa are separate experiments')
    if a.soa or a.precision:
        a.blocking = True
    if a.focused and not a.blocking:
        p.error('--focused requires --blocking')
    if a.blocking:
        a.heap = True
    if a.heap:
        a.norms = True
    if a.norms:
        a.simd = True
        if not a.blocking and a.metrics != ['cosine']:
            p.error('--norms requires --metrics cosine')
    if a.warmups < 0 or max(a.counts) > 10000:
        p.error('warmups must be nonnegative and counts must be <= 10000')
    if any(not re.fullmatch(r'(static|dynamic|guided)(,[1-9][0-9]*)?', s) for s in a.schedules):
        p.error('schedules must be static, dynamic or guided, optionally followed by ,chunk')
    for key in ('counts', 'k', 'metrics', 'threads', 'schedules'):
        setattr(a, key, list(dict.fromkeys(getattr(a, key))))
    return a


def capture(command, env):
    try:
        r = subprocess.run(command, cwd=ROOT, env=env, text=True, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, check=False)
        return {'returncode': r.returncode, 'output': r.stdout.strip()}
    except OSError as e:
        return {'returncode': None, 'output': str(e)}


def sha256(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda: f.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def extract(output, pattern):
    m = re.search(pattern, output, re.MULTILINE)
    if not m:
        raise RuntimeError(f'Cannot parse output: {pattern}')
    return m.groups()


def run_one(config, phase, repetition, index, env, args, folder):
    mode, metric, k, count, threads, schedule = config
    binary = ROOT / 'build' / BINARIES[mode]
    run_env = env.copy()
    if mode.startswith('openmp'):
        run_env.update(OMP_NUM_THREADS=str(threads), OMP_SCHEDULE=schedule,
                       OMP_PLACES=args.places, OMP_PROC_BIND=args.proc_bind, OMP_DYNAMIC='false')
    cmd = [str(binary), str(k), metric, str(count)]
    if args.precision:
        cmd.append('--predictions')
    r = subprocess.run(cmd, cwd=ROOT, env=run_env, text=True, capture_output=True)
    log = folder / 'logs' / f'{index:04d}.txt'
    log.write_text(f'{shlex.join(cmd)}\n{config}\n{phase} {repetition}\n'
                   f'\nSTDOUT\n{r.stdout}\nSTDERR\n{r.stderr}', encoding='utf-8')
    if r.returncode != 0:
        raise RuntimeError(f'Classifier exited with {r.returncode}; see {log}')
    correct, total = map(int, extract(r.stdout, r'^Correct predictions: (\d+) / (\d+)\s*$'))
    elapsed, = extract(r.stdout, r'^Execution time: ([0-9.eE+\-]+) s\s*$')
    training, = extract(r.stdout, r'^Training samples: (\d+)\s*$')
    dimensions, = extract(r.stdout, r'^Dimensions: (\d+)\s*$')
    actual_mode, = extract(r.stdout, r'^Mode: ([^\r\n]+)')
    actual_metric, = extract(r.stdout, r'^Metric: (\w+)\s*$')
    actual_k, = extract(r.stdout, r'^k: (\d+)\s*$')
    elapsed = float(elapsed)
    expected_mode = 'OpenMP' if mode.startswith('openmp') else 'sequential'
    actual_simd = bool(re.search(r'^Vectorization: SIMD\s*$', r.stdout, re.MULTILINE))
    actual_norms = bool(re.search(r'^Norm cache: compiled\s*$', r.stdout, re.MULTILINE))
    actual_heap = bool(re.search(r'^Heap reuse: compiled\s*$', r.stdout, re.MULTILINE))
    actual_block = bool(re.search(r'^Cache blocking: compiled\s*$', r.stdout, re.MULTILINE))
    actual_soa = bool(re.search(r'^Training layout: SoA\s*$', r.stdout, re.MULTILINE))
    actual_float = bool(re.search(r'^Distance accumulation: float\s*$', r.stdout, re.MULTILINE))
    predictions = ''
    if args.precision:
        predictions, = extract(r.stdout, r'^Predictions: ([0-9]+)$')
        if len(predictions) != count:
            raise RuntimeError(f'Unexpected prediction count: {log}')
    if actual_block:
        qb, = extract(r.stdout, r'^Query block: (\d+)\s*$')
        tb, = extract(r.stdout, r'^Training block: (\d+)\s*$')
        if (int(qb), int(tb)) != (args.query_block, args.train_block):
            raise RuntimeError(f'Unexpected tile sizes: {log}')
    if (total != count or not 0 <= correct <= total or actual_mode != expected_mode
            or actual_simd != ('_simd' in mode)
            or actual_norms != ('_norms' in mode)
            or actual_heap != ('_heap' in mode)
            or actual_block != ('_block' in mode)
            or actual_soa != mode.endswith('_soa')
            or actual_float != mode.endswith('_float')
            or actual_metric != metric or int(actual_k) != k or not math.isfinite(elapsed)
            or elapsed <= 0):
        raise RuntimeError(f'Invalid measurement (try a larger count if time rounds to zero): {log}')
    return dict(mode=mode, metric=metric, k=k, count=count, threads_requested=threads,
                schedule=schedule, phase=phase, repetition=repetition, order=index,
                training_samples=int(training), dimensions=int(dimensions), correct=correct,
                accuracy_percent=100 * correct / total, time_s=elapsed,
                query_block=args.query_block if actual_block else '',
                train_block=args.train_block if actual_block else '',
                predictions=predictions)


def write_summary(folder, rows):
    measured = [r for r in rows if r['phase'] == 'measurement']
    keys = ('mode', 'metric', 'k', 'count', 'threads_requested', 'schedule')
    groups = {}
    for r in measured:
        groups.setdefault(tuple(r[k] for k in keys), []).append(r)
    means = {key: statistics.mean(r['time_s'] for r in group)
             for key, group in groups.items()}
    summary = []
    for key, group in sorted(groups.items(), key=lambda item: (item[0][1:4], list(BINARIES).index(item[0][0]), item[0][5], item[0][4])):
        times = [r['time_s'] for r in group]
        mean = statistics.mean(times)
        mode, metric, k, count, threads, schedule = key
        precision_reference_mode = mode.removesuffix('_float')
        soa_reference_mode = precision_reference_mode.removesuffix('_soa')
        block_reference_mode = soa_reference_mode.removesuffix('_block')
        heap_reference_mode = block_reference_mode.removesuffix('_heap')
        reference_mode = heap_reference_mode.removesuffix('_norms')
        scalar_mode = reference_mode.removesuffix('_simd')
        scalar_seq = ('sequential', metric, k, count, 1, 'none')
        same_kernel_seq = (mode.replace('openmp', 'sequential', 1),
                           metric, k, count, 1, 'none')
        def ratio(reference):
            return means[reference] / mean if reference in means else ''
        speedup = ratio(scalar_seq)
        thread_speedup = means[same_kernel_seq] / mean
        simd_speedup = ratio((scalar_mode, metric, k, count, threads, schedule))
        row = dict(zip(keys, key))
        row.update(n=len(times), mean_s=mean, median_s=statistics.median(times),
                   std_s=statistics.stdev(times) if len(times) > 1 else '',
                   min_s=min(times), max_s=max(times), accuracy_percent=group[0]['accuracy_percent'],
                   speedup=speedup, efficiency_percent=100 * thread_speedup / threads,
                   thread_speedup=thread_speedup, simd_speedup=simd_speedup,
                   norms_speedup=ratio((reference_mode, metric, k, count, threads, schedule))
                   if '_simd' in mode else '',
                   heap_speedup=ratio((heap_reference_mode, metric, k, count, threads, schedule))
                   if mode.endswith('_heap') else '',
                   block_speedup=ratio((block_reference_mode, metric, k, count, threads, schedule))
                   if mode.endswith('_block') else '',
                   soa_speedup=ratio((soa_reference_mode, metric, k, count, threads, schedule))
                   if mode.endswith('_soa') else '',
                   query_block=group[0]['query_block'], train_block=group[0]['train_block'])
        row.update(precision_speedup='', prediction_disagreements='', accuracy_delta_pp='')
        if mode.endswith('_float'):
            reference_key = (precision_reference_mode, metric, k, count, threads, schedule)
            reference = groups[reference_key][0]
            row['precision_speedup'] = ratio(reference_key)
            row['prediction_disagreements'] = sum(a != b for a, b in zip(
                reference['predictions'], group[0]['predictions']))
            row['accuracy_delta_pp'] = row['accuracy_percent'] - reference['accuracy_percent']
        summary.append(row)
    with (folder / 'summary.csv').open('w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=list(summary[0]))
        writer.writeheader()
        for row in summary:
            writer.writerow({k: f'{v:.8f}' if isinstance(v, float) else v for k, v in row.items()})
    for row in summary:
        total_speedup = f"{row['speedup']:.3f}x" if row['speedup'] != '' else 'n/a'
        simd_speedup = f"{row['simd_speedup']:.3f}x" if row['simd_speedup'] != '' else 'n/a'
        block_speedup = f"{row['block_speedup']:.3f}x" if row['block_speedup'] != '' else 'n/a'
        soa_speedup = f"{row['soa_speedup']:.3f}x" if row['soa_speedup'] != '' else 'n/a'
        precision_info = (f" precision_speedup={row['precision_speedup']:.3f}x "
                          f"label_disagreements={row['prediction_disagreements']}"
                          if row['precision_speedup'] != '' else '')
        print(f"{row['metric']:9} k={row['k']:2} N={row['count']:5} {row['mode']:10} "
              f"p={row['threads_requested']:2} {row['schedule']:10} "
              f"mean={row['mean_s']:.4f}s speedup={total_speedup} "
              f"thread_eff={row['efficiency_percent']:.1f}% SIMD={simd_speedup} "
              f"block_speedup={block_speedup} soa_speedup={soa_speedup}{precision_info}")


def main():
    args = parse_args()
    # Avoid inherited OpenMP and alternative runtime settings contaminating experiments.
    env = {k: v for k, v in os.environ.items() if not k.startswith(('OMP_', 'GOMP_', 'KMP_'))}
    env['LC_ALL'] = 'C'
    configs = []
    for metric, k, count in itertools.product(args.metrics, args.k, args.counts):
        configs.append(('sequential', metric, k, count, 1, 'none'))
        configs.extend(('openmp', metric, k, count, p, s)
                       for s in args.schedules for p in args.threads)
        if args.simd:
            configs.append(('sequential_simd', metric, k, count, 1, 'none'))
            configs.extend(('openmp_simd', metric, k, count, p, s)
                           for s in args.schedules for p in args.threads)
        if args.norms:
            configs.append(('sequential_simd_norms', metric, k, count, 1, 'none'))
            configs.extend(('openmp_simd_norms', metric, k, count, p, s)
                           for s in args.schedules for p in args.threads)
        if args.heap:
            configs.append(('sequential_simd_norms_heap', metric, k, count, 1, 'none'))
            configs.extend(('openmp_simd_norms_heap', metric, k, count, p, s)
                           for s in args.schedules for p in args.threads)
        if args.blocking:
            configs.append(('sequential_simd_norms_heap_block', metric, k, count, 1, 'none'))
            configs.extend(('openmp_simd_norms_heap_block', metric, k, count, p, s)
                           for s in args.schedules for p in args.threads)
        if args.soa:
            configs.append(('sequential_simd_norms_heap_block_soa', metric, k, count, 1, 'none'))
            configs.extend(('openmp_simd_norms_heap_block_soa', metric, k, count, p, s)
                           for s in args.schedules for p in args.threads)
        if args.precision:
            configs.append(('sequential_simd_norms_heap_block_float', metric, k, count, 1, 'none'))
            configs.extend(('openmp_simd_norms_heap_block_float', metric, k, count, p, s)
                           for s in args.schedules for p in args.threads)
    if args.focused:
        configs = [c for c in configs if ('_block' if args.soa or args.precision else '_heap') in c[0]]
    stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S_%fZ')
    folder = args.output.resolve() / f'{"precision" if args.precision else "soa" if args.soa else "blocking" if args.blocking else "heap" if args.heap else "norms" if args.norms else "simd" if args.simd else "scalar"}_{stamp}'
    (folder / 'logs').mkdir(parents=True, exist_ok=False)
    print(f'Results: {folder}', flush=True)
    metadata = {'arguments': vars(args).copy(), 'timestamp_utc': stamp, 'status': 'incomplete',
                'git_head': capture(['git', 'rev-parse', 'HEAD'], env),
                'git_status': capture(['git', 'status', '--short'], env),
                'git_tags': capture(['git', 'tag', '--points-at', 'HEAD'], env),
                'hardware': capture(['lscpu'], env), 'memory': capture(['free', '-h'], env),
                'kernel': capture(['uname', '-a'], env),
                'compiler_default': capture(['g++', '--version'], env),
                'make_version': capture(['make', '--version'], env),
                'cpu_affinity': sorted(os.sched_getaffinity(0)) if hasattr(os, 'sched_getaffinity') else None,
                'dataset_sha256': {}, 'build_command': ['make', '-B', 'sequential', 'parallel'] +
                    (['simd', 'parallel-simd'] if args.simd else []) +
                    (['simd-norms', 'parallel-simd-norms'] if args.norms else []) +
                    (['simd-norms-heap', 'parallel-simd-norms-heap'] if args.heap else []) +
                    (['simd-norms-heap-block', 'parallel-simd-norms-heap-block',
                      f'QUERY_BLOCK={args.query_block}', f'TRAIN_BLOCK={args.train_block}'] if args.blocking else []),
                'speedup_definition': 'speedup: scalar sequential / current; thread_speedup: same kernel sequential / current; simd_speedup: same scalar configuration / current (includes norm caching if enabled); norms_speedup: matching original SIMD / current (blank for scalar); heap_speedup: matching norms variant / heap reuse variant; efficiency_percent: 100 * thread_speedup / requested threads',
                'timing': 'Classifier reported time; fresh process per run; 4 decimal places',
                'thread_counts': 'Requested thread counts; not measured inside parallel region'}
    if args.focused:
        metadata['build_command'] = ['make', '-B'] + ([] if args.soa or args.precision else ['simd-norms-heap', 'parallel-simd-norms-heap']) + [
                                     'simd-norms-heap-block', 'parallel-simd-norms-heap-block',
                                     f'QUERY_BLOCK={args.query_block}', f'TRAIN_BLOCK={args.train_block}']
    if args.soa:
        metadata['build_command'] += ['soa', 'parallel-soa']
    if args.precision:
        metadata['build_command'] += ['precision', 'parallel-precision']
        metadata['speedup_definition'] += '; precision_speedup: matching blocked double / blocked float; prediction_disagreements: differing labels vs matching double; accuracy_delta_pp: float minus double accuracy in percentage points'
    metadata['speedup_definition'] += '; soa_speedup: matching blocked AoS / blocked SoA'
    metadata['speedup_definition'] += '; block_speedup: matching heap variant / blocked variant; absent reference = blank'
    def save_metadata():
        (folder / 'metadata.json').write_text(json.dumps(metadata, indent=2, default=str) + '\n', encoding='utf-8')
    save_metadata()
    try:
        for name in ('train-images-idx3-ubyte', 'train-labels-idx1-ubyte',
                     't10k-images-idx3-ubyte', 't10k-labels-idx1-ubyte'):
            metadata['dataset_sha256'][name] = sha256(ROOT / 'data' / 'mnist' / name)
        print('Building selected variants...', flush=True)
        metadata['build'] = capture(metadata['build_command'], env)
        (folder / 'build.log').write_text(metadata['build']['output'] + '\n', encoding='utf-8')
        save_metadata()
        if metadata['build']['returncode'] != 0:
            raise RuntimeError('Build failed; see build.log')
        metadata['binary_sha256'] = {name: sha256(ROOT / 'build' / name)
                                     for name in sorted({BINARIES[c[0]] for c in configs})}
        save_metadata()
        rng = random.Random(args.seed)
        rows, expected, dataset_shapes = [], {}, {}
        index = 0
        total_runs = len(configs) * (args.warmups + args.repeats)
        with (folder / 'raw.csv').open('w', newline='', encoding='utf-8') as f:
            writer = None
            for phase, rounds in [('warmup', args.warmups), ('measurement', args.repeats)]:
                for repetition in range(1, rounds + 1):
                    order = configs.copy()
                    rng.shuffle(order)
                    for config in order:
                        index += 1
                        print(f'[{index}/{total_runs}] {phase} {repetition}: {config}', flush=True)
                        row = run_one(config, phase, repetition, index, env, args, folder)
                        if writer is None:
                            writer = csv.DictWriter(f, fieldnames=list(row))
                            writer.writeheader()
                        writer.writerow(row)
                        f.flush()
                        rows.append(row)
                        key = config[1:4]
                        shape = (row['training_samples'], row['dimensions'])
                        if dataset_shapes.setdefault(key, shape) != shape:
                            raise RuntimeError('Dataset shape mismatch')
                        # Precision may change labels; require reproducibility within each precision family.
                        family = config[0].endswith('_float') if args.precision else False
                        signature = (row['correct'], *shape, row['predictions'])
                        if expected.setdefault((*key, family), signature) != signature:
                            raise RuntimeError('Accuracy or dataset mismatch; inspect raw.csv and logs')
                        print(f"  {row['time_s']:.4f}s | {row['accuracy_percent']:.2f}%", flush=True)
        write_summary(folder, rows)
        metadata['status'] = 'complete'
        save_metadata()
        print(f'Completed: {folder}', flush=True)
        return 0
    except (Exception, KeyboardInterrupt) as e:
        metadata['status'] = 'failed' if not isinstance(e, KeyboardInterrupt) else 'interrupted'
        metadata['error'] = str(e)
        save_metadata()
        print(f'Benchmark stopped: {e}\nPartial results: {folder}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
