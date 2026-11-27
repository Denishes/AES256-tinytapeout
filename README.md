# AES-256 Tiny Tapeout — iterative GF S-box

AES-256 encryption of a single 128-bit block, using Dinis Santos's supplied
iterative datapath and composite-field S-box. One round per clock; round keys
are generated one round ahead. Sixteen state S-boxes and four key-schedule
S-boxes are reused across rounds.

Top: `tt_um_dinis_aes256`. Core: `AES_Encryption` with `start` and `done` added.
Core latency is 14 clock periods from acceptance to `done`; minimum initiation
interval is 15. The synchronous byte wrapper exposes `VALID` 16 periods after
an accepted external `START` (1.6 us at the requested 10 MHz clock).

## Interface

Keep the previous protocol: LOAD one key-selector byte (0..7), then 16 plaintext
bytes; pulse START; wait for VALID; sample each output byte before a NEXT edge.
All input and output bytes are in conventional hexadecimal order, MSB first.
There is no nonce/counter or ChaCha little-endian word conversion.
See [docs/info.md](docs/info.md) for the complete pin and transaction definition.

The eight built-in keys are public test presets. This implements the AES block
primitive, without padding, authentication or a message encryption mode.

## Run tests

Use Python with the dependencies from `test/requirements.txt`, plus Icarus Verilog.
The cocotb executable must come from the intended Python environment. A copied
virtual environment can contain paths pointing to its previous directory.

```sh
python3 -m pip install -r test/requirements.txt
python3 test/run.py
make -C test clean
make -C test WAVES=1
```

The standalone runner checks all 256 S-box inputs, 130 arbitrary-key core
vectors, exact core latency/II, reset at every round, and 72 wrapper vectors.
The cocotb tests additionally exercise all preset keys, exact external latency,
read pauses, busy-command rejection, buffered requests, and reset/abort/
deselection at every processing phase. Expected AES values are independently
checked with PyCryptodome. `test/vectors.json` is committed so gate-level and
bundled cocotb environments do not need to import that package during simulation.

First known-answer transaction: selector `00`, plaintext
`00112233445566778899aabbccddeeff`, ciphertext
`8ea2b7ca516745bfeafc49904b496089`.

Waveform: `test/sim_build/tb.fst` with Icarus/cocotb WAVES=1. The test workflow
uploads FST/VCD and results.xml. Open FST at https://app.surfer-project.org/.

## Physical implementation

The copied project's `3x2` allocation and 100 ns clock constraint are retained
as an unverified starting point. Change `project.tiles` to `4x2` in `info.yaml`
if that is the budget you want to test. Neither allocation is claimed to fit.
The existing SKY130 GDS/precheck/gate-level/viewer workflows are retained.

`make synth LIBERTY=/absolute/path/to/sky130_hd.lib` is an optional unconstrained
cell-area estimate. It does not establish routed utilization or timing closure.
Only physical implementation and its checks can confirm fit.

## Repository

The copied folder originally retained the ChaCha20-V2 remote. Check `git remote -v`
and connect your separate AES repository before any push. No Git remotes or
commits are changed by this adaptation.

## Sources

- Supplied AES_Encryption.v, SubBytes.v, Shift_Rows.v, MixColumn.v and Sbox.v.
- AES_Encryption: request/completion handshake added; datapath/schedule retained.
- Sbox: unused wires/helpers removed; all 256 outputs verified.
- Key.v and DFF_128.v are not needed by this iterative architecture.
- Reference library: https://www.pycryptodome.org/src/cipher/aes
