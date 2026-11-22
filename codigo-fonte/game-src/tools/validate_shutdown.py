"""Repeat the rendered workload and verify process exit, with isolated saves.

This is a shutdown diagnostic, not a performance comparison or a guarantee
against intermittent driver faults. A completed workload alone is not a pass.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--executable', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--runs', type=int, default=3)
    parser.add_argument('--driver', choices=['opengl3', 'opengl3_angle'], help='Optional rendering driver override')
    args = parser.parse_args()
    if not 1 <= args.runs <= 100:
        parser.error('--runs must be between 1 and 100')
    executable = args.executable.resolve(strict=True)
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    report = {
        'method': 'Sequential rendered 1920-tick light-load runs; each process must complete the workload AND exit with code zero. Isolated saves. No debugger. Not a performance comparison.',
        'executable_sha256': hashlib.sha256(executable.read_bytes()).hexdigest(),
        'rendering_driver': args.driver or 'project_default',
        'requested_runs': args.runs,
        'complete': False, 'passed': False, 'runs': [],
    }
    for index in range(args.runs):
        folder = output / str(index)
        runtime = folder / 'runtime'
        runtime.mkdir(parents=True)
        env = os.environ.copy()
        env.update(APPDATA=str(runtime), LOCALAPPDATA=str(runtime))
        began = time.monotonic()
        with (folder / 'game.log').open('w', encoding='utf-8') as log:
            try:
                process = subprocess.run(
                    [str(executable), *(['--rendering-driver', args.driver] if args.driver else []),
                     '--', '--performance-fixed', '--perf-light'],
                    env=env, stdout=log, stderr=subprocess.STDOUT, timeout=180)
                code = process.returncode
            except subprocess.TimeoutExpired:
                code = 'timeout'
        content = (folder / 'game.log').read_text(encoding='utf-8', errors='replace')
        row = {'run': index, 'exit_code': code,
               'wall_seconds': round(time.monotonic() - began, 2),
               'workload_completed': 'FIXED_PERF_RESULT' in content,
               'script_errors': 'SCRIPT ERROR' in content or 'ERROR:' in content}
        row['passed'] = code == 0 and row['workload_completed'] and not row['script_errors']
        report['runs'].append(row)
        report['complete'] = len(report['runs']) == args.runs
        report['passed'] = report['complete'] and all(r['passed'] for r in report['runs'])
        (output / 'shutdown.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
        print(json.dumps(row), flush=True)
    return 0 if report['passed'] else 1


if __name__ == '__main__':
    raise SystemExit(main())
