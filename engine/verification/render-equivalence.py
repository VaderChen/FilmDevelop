#!/usr/bin/env python3
"""以相同編譯選項建置基線與目前的 C++ CPU 管線，逐案比對像素摘要並量測耗時與峰值記憶體。

基線目錄需保留 `engine/cpp` 與 `experiments/PhotoCoreCpp/{src,include,third_party}` 的相對結構；
未指定時自 `--baseline-ref` 取出 Git 版本，不使用已最佳化的來源覆蓋基線。
"""
import argparse, datetime, hashlib, json, platform, shutil, statistics, subprocess
from pathlib import Path
root = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--baseline', type=Path)
parser.add_argument('--baseline-ref', default='e9b17d46e4367030b5b82aadf230e2bd6a320fe0')
parser.add_argument('--output', type=Path, default=root / 'build/compute-optimization-round4')
parser.add_argument('--bench', action='store_true')
parser.add_argument('--only-bench', action='store_true', help='略過逐案比對；量測本身仍核對輸出摘要')
parser.add_argument('--rounds', type=int, default=3)
parser.add_argument('--sanitize', choices=['address,undefined', 'thread'])
parser.add_argument('--filter', default='')
args = parser.parse_args()
out = args.output.resolve(); out.mkdir(parents=True, exist_ok=True)
modules = ['core', 'pfm', 'film_data', 'film_image', 'film_development', 'film_spectral', 'film_scanner', 'film_optics', 'film_digital']
def baseline_tree():
    if args.baseline: return args.baseline
    tree = out / f'baseline-{args.baseline_ref[:12]}'
    if not tree.exists():
        # 完整解開後才換成正式名稱，中斷時不會留下缺檔的基線。
        partial = out / (tree.name + '.partial'); shutil.rmtree(partial, ignore_errors=True); partial.mkdir()
        archive = subprocess.run(['git', '-C', str(root), 'archive', args.baseline_ref, 'engine/cpp',
            'experiments/PhotoCoreCpp/src', 'experiments/PhotoCoreCpp/include', 'experiments/PhotoCoreCpp/third_party'], check=True, capture_output=True).stdout
        subprocess.run(['tar', '-x', '-C', str(partial)], input=archive, check=True)
        partial.rename(tree)
    return tree
def build(name, tree, sanitize=None):
    core = tree / 'experiments/PhotoCoreCpp'
    binary = out / (f'render-{name}' + (f'-{sanitize.split(",")[0]}' if sanitize else ''))
    flags = ['-std=c++17', '-O3' if not sanitize else '-O1', '-DNDEBUG', '-fno-fast-math', '-ffp-contract=off', '-Wall', '-Wextra', '-Wpedantic']
    if not sanitize: flags.append('-DFILMDEVELOP_TRACK_MEMORY')
    if sanitize:
        flags += [f'-fsanitize={sanitize}', '-fno-omit-frame-pointer', '-g', '-fno-sanitize-recover=all']
    subprocess.run(['c++', *flags, '-I', str(tree / 'engine/cpp'), '-I', str(core / 'include'), '-I', str(core / 'src'), '-isystem', str(core / 'third_party'),
        str(root / 'engine/verification/render-equivalence.cpp'), *[str(core / f'src/{m}.cpp') for m in modules], '-pthread', '-o', str(binary)], check=True)
    return binary
def cached(binary, mode):
    # 基線輸出具決定性；日期戳記隨日期改變，因此日期一併納入快取鍵。
    key = hashlib.sha256(b''.join([binary.read_bytes(), (root / 'desktop/internal/recipes/catalog.json').read_bytes(), mode.encode(), args.filter.encode(), str(datetime.date.today()).encode()])).hexdigest()[:24]
    path = out / f'baseline-{key}.json'
    if not path.exists(): path.write_text(json.dumps(run(binary, mode)))
    return json.loads(path.read_text())
def run(binary, mode):
    command = [str(binary), str(root / 'experiments/PhotoCoreCpp/data'), str(root / 'desktop/internal/recipes/catalog.json'), mode]
    if args.filter: command.append(args.filter)
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode: raise SystemExit(f'{binary.name} 失敗：\n{result.stderr[-4000:]}')
    return json.loads(result.stdout)['cases']
def sources(tree):
    core = tree / 'experiments/PhotoCoreCpp'
    files = sorted([*(tree / 'engine/cpp').glob('*.hpp'), *(core / 'src').glob('*.[ch]pp'), *(core / 'include/photocore').glob('*.hpp')])
    return {str(f.relative_to(tree)): hashlib.sha256(f.read_bytes()).hexdigest() for f in files}
if args.only_bench: args.bench = True
if args.sanitize:
    cases = run(build('current', root, args.sanitize), 'verify')
    print(json.dumps({'passed': True, 'sanitizer': args.sanitize, 'cases': len(cases)}, ensure_ascii=False)); raise SystemExit
baseline = baseline_tree()
before, after = build('baseline', baseline), build('current', root)
old, new = ([], []) if args.only_bench else (cached(before, 'verify'), run(after, 'verify'))
assert [c['case'] for c in old] == [c['case'] for c in new], '兩份來源的測例不同'
unexpected = [c['case'] for c in old if 'error' in c and not c['case'].startswith('invalid/')]
assert not unexpected, f'測例未產生影像：{unexpected[:5]}'
failures = [{'case': a['case'], 'baseline': a, 'current': b} for a, b in zip(old, new) if a != b]
report = {'passed': not failures, 'platform': platform.platform(), 'cases': len(old), 'rejectedCases': sum('error' in c for c in old),
          'failures': failures, 'baselineSources': sources(baseline), 'currentSources': sources(root)}
if args.bench and not failures:
    samples = {}
    for _ in range(args.rounds):
        for name, binary in (('baseline', before), ('current', after)):
            for case in run(binary, 'bench'):
                item = samples.setdefault(case['case'], {'width': case['width'], 'height': case['height'], 'baseline': [], 'current': [], 'baselineCpu': [], 'currentCpu': [], 'digests': set(), 'peak': {}, 'allocated': {}})
                item[name] += case['samples']; item[name + 'Cpu'] += case['processorSamples']; item['digests'].add(case['digest'])
                item['peak'][name] = case['peakBytes']; item['allocated'][name] = case['allocatedBytes']
    report['benchmarks'] = []
    for name, item in samples.items():
        assert len(item['digests']) == 1, f'{name} 量測輸出不一致'
        a, b, ca, cb = (statistics.median(item[k]) for k in ('baseline', 'current', 'baselineCpu', 'currentCpu'))
        report['benchmarks'].append({'case': name, 'width': item['width'], 'height': item['height'], 'baselineMs': round(a, 3), 'currentMs': round(b, 3),
            'speedup': round(a / b, 2), 'baselineCpuMs': round(ca, 3), 'currentCpuMs': round(cb, 3), 'cpuReduction': round(1 - cb / ca, 4), 'baselinePeakBytes': item['peak']['baseline'], 'currentPeakBytes': item['peak']['current'],
            'baselineAllocatedBytes': item['allocated']['baseline'], 'currentAllocatedBytes': item['allocated']['current'], 'baselineSamples': item['baseline'], 'currentSamples': item['current']})
(out / 'report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
for item in report.get('benchmarks', []):
    print(f"{item['case']:36} {item['width']}x{item['height']} {item['baselineMs']:10.2f} → {item['currentMs']:9.2f} ms  {item['speedup']:.2f}×   CPU {item['baselineCpuMs']:.0f} → {item['currentCpuMs']:.0f} ms ({-item['cpuReduction']:+.0%})   峰值 {item['baselinePeakBytes']/2**20:.0f} → {item['currentPeakBytes']/2**20:.0f} MiB")
print(json.dumps({'passed': report['passed'], 'cases': report['cases'], 'rejectedCases': report['rejectedCases'], 'failures': [f['case'] for f in failures][:20], 'report': str(out / 'report.json')}, ensure_ascii=False))
raise SystemExit(0 if report['passed'] else 1)
