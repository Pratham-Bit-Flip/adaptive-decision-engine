from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
R = ROOT / 'reports'

# Check all stages
for mode in ('identity', 'rtl', 'synth', 'mapped',
             'route', 'pack', 'negative'):

    assert int((R / f'{mode}_exit.txt').read_text()) == 0, mode
    print(mode, "PASS")

# Check simulation
for mode in ('rtl', 'mapped'):
    log = (R / f'top_{mode}.log').read_text()

    assert 'ALL TESTS PASS' in log
    assert 'FAIL' not in log

# Check synthesis
log = (R / 'synthesis.log').read_text()
assert 'Found and reported 0 problems.' in log

# Check timing
route = json.loads((R / 'route.json').read_text())
timing = next(iter(route['fmax'].values()))

assert timing['constraint'] == 12
assert timing['achieved'] >= 12

# Check bitstream
data = (ROOT / 'build/fpga.bin').read_bytes()
repacked = (ROOT / 'build/repacked.bin').read_bytes()

assert data == repacked
assert len(data) > 0

# Generate summary
summary = {
    'project': 'Adaptive Decision Engine',
    'simulation': 'PASS',
    'synthesis': 'PASS',
    'routing': 'PASS',
    'clock_mhz': 12,
    'fmax_mhz': timing['achieved'],
    'utilization': route['utilization'],
    'bitstream_bytes': len(data),
    'physical_deployment': 'Not performed'
}

(R / 'summary.json').write_text(json.dumps(summary, indent=2))

print('ADE_SOFTWARE_VERIFICATION_PASS')