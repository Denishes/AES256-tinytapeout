#!/usr/bin/env python3
"""Exploratory SKY130 mapping. No timing constraints or physical verification."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path
p = argparse.ArgumentParser()
p.add_argument('--liberty', type=Path, required=True)
p.add_argument('--top', default='tt_um_dinis_aes256', choices=['tt_um_dinis_aes256','AES_Encryption'])
a = p.parse_args()
lib = a.liberty.resolve(strict=True)
root = Path(__file__).resolve().parents[1]
out = root / 'reports' / a.top
out.mkdir(parents=True, exist_ok=True)
def q(x):
    return '"' + str(x).replace('\\', '/').replace('"', '\\"') + '"'
sources = ' '.join(q(f) for f in sorted((root / 'src').glob('*.v')))
script = f'''read_verilog -sv {sources}
synth -top {a.top} -flatten
dfflibmap -liberty {q(lib)}
abc -liberty {q(lib)}
clean
read_liberty -lib {q(lib)}
check -assert
stat -liberty {q(lib)}
write_verilog -noattr -noexpr {q(out / 'mapped.v')}
write_json {q(out / 'mapped.json')}
'''
(out / 'synth.ys').write_text(script)
subprocess.run(['yosys', '-l', str(out / 'synthesis.log'), '-s', str(out / 'synth.ys')], check=True)
(out / 'provenance.json').write_text(json.dumps({
    'liberty': str(lib), 'liberty_sha256': hashlib.sha256(lib.read_bytes()).hexdigest(),
    'note': 'Unconstrained mapping. No timing closure, floorplan, CTS, routing, DRC or LVS.'
}, indent=2) + '\n')
