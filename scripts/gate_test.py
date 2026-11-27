#!/usr/bin/env python3
"""Zero-delay mapped-netlist test; not the official powered gate-level test."""
import argparse
import subprocess
import sys
from pathlib import Path
p = argparse.ArgumentParser()
p.add_argument('--liberty', type=Path, required=True)
a = p.parse_args()
r = Path(__file__).resolve().parents[1]
b = r / 'test/build'
subprocess.run([sys.executable, str(r / 'test/run.py')], check=True)
subprocess.run(['yosys', '-p', f'read_liberty -ignore_miss_func "{a.liberty.resolve()}"; write_verilog -noattr "{b}/cells.v"'], check=True)
sys.path.insert(0, str(r / 'test'))
from preset_vectors import cases
subprocess.run(['iverilog','-g2012','-s','tb',f'-Ptb.N={len(list(cases()))}',
                '-o',str(b/'gate_sim'),str(b/'cells.v'),
                str(r/'reports/tt_um_dinis_aes256/mapped.v'),str(r/'test/tb.sv')],check=True)
subprocess.run(['vvp',str(b/'gate_sim')],cwd=b,check=True)
