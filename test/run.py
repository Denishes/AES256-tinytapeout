#!/usr/bin/env python3
"""S-box exhaustive test, core tests and wrapper/protocol regression."""
from pathlib import Path
import random
import subprocess
from preset_vectors import cases, selected_key
from reference import encrypt_block, sbox_reference, self_test
root = Path(__file__).resolve().parents[1]
build = root / "test" / "build"
build.mkdir(exist_ok=True)
sources = [str(p) for p in sorted((root / "src").glob("*.v"))]
self_test()
vectors = list(cases())
for frame, expected in vectors:
    assert encrypt_block(selected_key(frame[0]), frame[1:]) == expected
def write_hex(name, rows):
    (build / name).write_text("\n".join(rows) + "\n")
write_hex("frames.hex", (f.hex() for f, _ in vectors))
write_hex("expected.hex", (e.hex() for _, e in vectors))
write_hex("sbox.hex", (f"{sbox_reference(i):02x}" for i in range(256)))
rng = random.Random(25614)
core_cases = [(bytes(range(32)), bytes.fromhex("00112233445566778899aabbccddeeff")),
              (bytes(32), bytes(16))]
core_cases += [(rng.randbytes(32), rng.randbytes(16)) for _ in range(128)]
write_hex("core_frames.hex", ((k + p).hex() for k, p in core_cases))
write_hex("core_expected.hex", (encrypt_block(k, p).hex() for k, p in core_cases))
for top, bench, n in [("tb_sbox", "tb_sbox.sv", None),
                      ("tb_core", "tb_core.sv", len(core_cases)),
                      ("tb", "tb.sv", len(vectors))]:
    cmd = ["iverilog", "-g2012", "-s", top, "-o", str(build / top)]
    if n is not None:
        cmd += [f"-P{top}.N={n}"]
    subprocess.run(cmd + sources + [str(root / "test" / bench)], check=True)
    subprocess.run(["vvp", str(build / top)], cwd=build, check=True)
