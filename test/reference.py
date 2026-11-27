"""Independent AES-256 single-block oracle using PyCryptodome."""
from Crypto.Cipher import AES

def encrypt_block(key, plaintext):
    if len(key) != 32 or len(plaintext) != 16:
        raise ValueError("Expected a 32-byte key and 16-byte plaintext")
    return AES.new(key, AES.MODE_ECB).encrypt(plaintext)

def self_test():
    assert encrypt_block(bytes(range(32)), bytes.fromhex(
        "00112233445566778899aabbccddeeff"
    )).hex() == "8ea2b7ca516745bfeafc49904b496089"

def sbox_reference(x):
    def mul(a, b):
        result = 0
        for _ in range(8):
            if b & 1:
                result ^= a
            a = ((a << 1) ^ (0x11b if a & 0x80 else 0)) & 255
            b >>= 1
        return result
    inv, base, exponent = 1, x, 254
    while exponent:
        if exponent & 1:
            inv = mul(inv, base)
        base = mul(base, base)
        exponent >>= 1
    def rol(v, n):
        return ((v << n) | (v >> (8 - n))) & 255
    return inv ^ rol(inv, 1) ^ rol(inv, 2) ^ rol(inv, 3) ^ rol(inv, 4) ^ 0x63
