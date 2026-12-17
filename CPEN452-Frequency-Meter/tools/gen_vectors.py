#!/usr/bin/env python3
"""Generate shared test vectors for fm_core.c (decimal) and freq_format.sv (hex)."""
import random, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import fm_ref as R

random.seed(452)
cases = []

# corner cases: around every power of ten and every rounding boundary
for e in range(3, 16):
    base = 10 ** e
    for delta in (-1, 0, 1, base // 2, -base // 2):
        for mult in (1, 5, 9, 99, 999, 9999, 99999):
            q = base * mult + delta
            if 0 < q < 10**17:
                cases.append(q)
# log-uniform random values
for _ in range(4000):
    e = random.uniform(3, 15.9)
    cases.append(int(10 ** e))
# the exact values the meter will really produce
for f in (0.05, 0.1, 0.2, 0.5, 1, 10, 100, 1e3, 1e4, 1e5, 1e6, 2e6, 5e6, 1e7, 2e7, 4e7, 1e8, 2e8):
    q = int(round(f * 1e6))
    cases += [q, q + 1, q - 1, int(q * 1.00003), int(q * 0.99997)]

vec = []
for q in cases:
    for d in (3, 4) if random.random() < 0.7 else range(1, 7):
        d = int(d)
        vec.append((q, d))

here = os.path.dirname(os.path.abspath(__file__))
c_out = os.path.join(here, "..", "stm32", "host_test", "vec_text.txt")

with open(c_out, "w") as fc:
    for q, d in vec:
        fc.write(f"{q} {d} {R.fmt_text(q, d)}\n")
print("vectors:", len(vec))
