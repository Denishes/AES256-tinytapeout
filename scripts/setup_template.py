#!/usr/bin/env python3
"""Copy this AES project into a new directory, without inherited Git remotes."""
import argparse
import shutil
from pathlib import Path
p = argparse.ArgumentParser()
p.add_argument('destination', type=Path)
a = p.parse_args()
src = Path(__file__).resolve().parents[1]
dst = a.destination.resolve()
if dst.exists() or src == dst or src in dst.parents:
    raise SystemExit('Choose a new destination outside this project.')
shutil.copytree(src, dst, ignore=shutil.ignore_patterns(
    '.git','.venv','build','sim_build','reports','runs','tt_submission',
    '__pycache__','*.fst','*.vcd','results.xml','.DS_Store',
    'gate_level_netlist.v','user_config.json','config_merged.json'))
print('Copied source to',dst)
print('Initialize Git and configure your AES repository before pushing.')
