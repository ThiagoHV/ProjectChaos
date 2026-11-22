"""Run real Godot/Windows diagnostics with isolated saves; Python standard library only."""
import argparse
from contextlib import nullcontext
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    engine = parser.add_mutually_exclusive_group(required=True)
    engine.add_argument('--godot', type=Path, help='Godot 4.5.1 console executable')
    engine.add_argument('--executable', type=Path, help='Exported ProjectChaos.exe')
    parser.add_argument('--extended', action='store_true', help='Also run catalog, balance and 50 Infinite waves')
    parser.add_argument('--lifecycle', action='store_true', help='Also run 30 rendered restart/pause/settings/menu cycles')
    parser.add_argument('--output', type=Path, required=True, help='New directory for logs and reports')
    args = parser.parse_args()
    executable = (args.godot or args.executable).resolve(strict=True)
    project = Path(__file__).resolve().parents[1]
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    tests = [('self-test', 'test-results.json')]
    if args.executable:
        tests.append(('smoke-test', 'export-combat-0.10.png'))
    if args.extended:
        tests += [('catalog-test', 'catalog-runtime-0.10.json'),
                  ('balance-test', 'balance-matrix.json'),
                  ('soak-test', 'endurance-0.10.json'), ('evasion-replay', 'evasion-replay.json'), ('combination-replay', 'combination-replay.json'), ('tutorial-replay', 'tutorial-replay.json')]
    if args.lifecycle:
        tests.append(('lifecycle-test', 'lifecycle-0.10.json'))
    rows = []
    with nullcontext(output / 'runtime') as runtime:
        runtime.mkdir()
        env = os.environ.copy()
        env.update(APPDATA=str(runtime), LOCALAPPDATA=str(runtime))
        # Editor runs write reports into documentation; exported runs use user://tests.
        def execute(name, flags):
            with (output / (name + '.log')).open('w', encoding='utf-8') as log:
                try:
                    result = subprocess.run([str(executable), *flags], env=env,
                                            stdout=log, stderr=subprocess.STDOUT, timeout=900)
                    code = result.returncode
                except subprocess.TimeoutExpired:
                    code = 'timeout'
            content = (output / (name + '.log')).read_text(encoding='utf-8', errors='replace')
            row = {'test': name, 'exit_code': code,
                   'script_errors': 'SCRIPT ERROR' in content or 'ERROR:' in content}
            rows.append(row)
            return row

        if args.godot:
            row = execute('import', ['--headless', '--path', str(project), '--editor', '--import', '--quit'])
            if row['exit_code'] != 0 or row['script_errors']:
                tests = []
        for name, report in tests:
            previous = project / 'documentation' / report
            previous_mtime = previous.stat().st_mtime_ns if args.godot and previous.is_file() else None
            flags = [] if name in ['smoke-test', 'lifecycle-test'] else ['--headless']
            if args.godot:
                flags += ['--path', str(project)]
            row = execute(name, [*flags, '--', '--' + name])
            candidates = [project / 'documentation' / report] if args.godot else list(runtime.rglob(report))
            row['report_found'] = bool(candidates and candidates[0].is_file()
                                       and (not args.godot or candidates[0].stat().st_mtime_ns != previous_mtime))
            if row['report_found']:
                source = candidates[0]
                shutil.copy2(source, output / report)
                if source.suffix == '.json':
                    data = json.loads(source.read_text(encoding='utf-8'))
                    row['report_passed'] = data.get('passed', False)
                    row['checks'] = data.get('checks', len(data.get('rows', [])))
            if row['exit_code'] != 0 or row['script_errors']:
                break
        passed = bool(rows) and all(
            row['exit_code'] == 0 and not row['script_errors']
            and row.get('report_found', True) and row.get('report_passed', True)
            for row in rows)
        summary = {'version': '0.10', 'passed': passed, 'tests': rows,
                   'executable_sha256': hashlib.sha256(executable.read_bytes()).hexdigest(),
                   'saves': 'Isolated output/runtime APPDATA; real user saves untouched.',
                   'limits': 'Automated integration only; not human balance or hardware certification.'}
        (output / 'validation.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    return 0 if passed else 1


if __name__ == '__main__':
    raise SystemExit(main())
