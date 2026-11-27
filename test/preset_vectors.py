"""Software-generated AES fixtures, usable by RTL and gate-level cocotb tests."""
import json
from pathlib import Path

def selected_key(selector):
    if not 0 <= selector < 8:
        raise ValueError("Selector must be 0..7")
    return bytes(range(selector * 32, selector * 32 + 32))

def cases():
    for item in json.loads(Path(__file__).with_name("vectors.json").read_text()):
        yield bytes.fromhex(item["frame"]), bytes.fromhex(item["ciphertext"])
