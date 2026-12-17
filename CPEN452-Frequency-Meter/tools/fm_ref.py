#!/usr/bin/env python3
"""
fm_ref.py - golden reference model for the CPEN452 Wide-Range Frequency Meter.

The same formulas are implemented twice:
    1. here (Python, exact integer maths)  -> the "golden" answer
    2. stm32/fm_core.c                    -> checked against this file on the PC

All frequencies are carried as an INTEGER number of micro-hertz (uHz) so that
no floating point is needed.
"""

CLK_PPM = 50          # assumed oscillator tolerance (ppm) on BOTH boards


# ---------------------------------------------------------------- digits ----
def sig_digits(n_counts: int, extra_ppm: int = CLK_PPM) -> int:
    """How many significant digits does the measurement justify?
    relative uncertainty u = 1/n_counts + clock tolerance.  The last printed
    digit must be coarser than u:  u <= 10^-d  ->  d digits."""
    u_ppm = 1_000_000 // max(n_counts, 1) + extra_ppm
    if u_ppm <= 10:
        return 5
    if u_ppm <= 100:
        return 4
    if u_ppm <= 1000:
        return 3
    if u_ppm <= 10000:
        return 2
    return 1


# ---------------------------------------------------------- frequency maths --
def q_from_capture(edges: int, ticks: int, clk_hz: int) -> int:
    """Reciprocal method: f = edges * clk / ticks, in uHz, rounded to nearest."""
    num = edges * clk_hz * 1_000_000
    return (2 * num + ticks) // (2 * ticks)


def q_from_count(count: int, gate_ms: int) -> int:
    """Gated counting: f = count / gate, in uHz (exact)."""
    return count * 1_000_000_000 // gate_ms


# --------------------------------------------------------------- rounding ----
def round_sig(q: int, d: int) -> int:
    """Round q (integer) to d significant decimal digits, half-up."""
    if q <= 0:
        return 0
    n = len(str(q))
    if n <= d:
        return q
    drop = n - d
    p = 10 ** drop
    return ((q + p // 2) // p) * p


# -------------------------------------------------- STM32 text (UART) format --
def fmt_text(q: int, d: int) -> str:
    """'1.000 kHz', '0.05000 Hz', '12.34 MHz' ... (units Hz / kHz / MHz)."""
    r = round_sig(q, d)
    if r == 0:
        return "0 Hz"
    if r >= 10 ** 15:
        return "OVER"
    L1 = len(str(r)) - 1
    if L1 <= 8:
        unit, uexp = "Hz", 6
    elif L1 <= 11:
        unit, uexp = "kHz", 9
    else:
        unit, uexp = "MHz", 12
    dec = d - 1 - L1 + uexp
    dec = max(0, min(dec, uexp))
    ip = r // 10 ** uexp
    fp = r % 10 ** uexp
    if dec == 0:
        return f"{ip} {unit}"
    frac = fp // 10 ** (uexp - dec)
    return f"{ip}.{frac:0{dec}d} {unit}"


# ------------------------------------------------ FPGA 6-digit display format -
BLANK = 15
UNIT_MHZ_SMALL, UNIT_HZ, UNIT_KHZ, UNIT_MHZ = 0, 1, 2, 3   # mHz, Hz, kHz, MHz


def fmt_display(q: int, d: int):
    """Return (unit_code, [HEX5..HEX0 digits, 15 = blank], overflow).
    Layout 'XXX.XXX' - the decimal point sits between HEX3 and HEX2.
    unit window offsets s = 0,3,6,9 for mHz, Hz, kHz, MHz."""
    r = round_sig(q, d)
    if r >= 10 ** 15:
        return (UNIT_MHZ, [BLANK] * 6, True)
    L1 = (len(str(r)) - 1) if r > 0 else 0
    if L1 <= 5:
        unit, s = UNIT_MHZ_SMALL, 0
    elif L1 <= 8:
        unit, s = UNIT_HZ, 3
    elif L1 <= 11:
        unit, s = UNIT_KHZ, 6
    else:
        unit, s = UNIT_MHZ, 9
    digs = []
    for p in range(5, -1, -1):             # HEX5 .. HEX0
        idx = s + p
        dig = (r // 10 ** idx) % 10
        inside_sig = (idx <= L1) and (idx >= L1 - d + 1)
        force_zero = (p == 3) and (L1 < s + 3)
        digs.append(dig if (inside_sig or force_zero) else BLANK)
    return (unit, digs, False)


def display_to_string(unit, digs, ovf=False):
    """Human readable rendering of the 6 digits (for test logs)."""
    if ovf:
        return "OFL"
    names = ["mHz", "Hz", "kHz", "MHz"]
    ch = ["." if False else (" " if x == BLANK else str(x)) for x in digs]
    return "".join(ch[:3]) + "." + "".join(ch[3:]) + " " + names[unit]


if __name__ == "__main__":
    tests = [
        (200_000, 4), (50_000, 4), (500_000, 4), (1_000_000, 4), (10_000_000, 4),
        (100_000_000, 4), (1_000_000_000, 4), (10_000_000_000, 4),
        (1_234_567_890, 4), (999_950_000, 4), (12_345_000_000_000, 4),
        (20_000_000_000_000, 3),
    ]
    for q, d in tests:
        u, dg, o = fmt_display(q, d)
        print(f"{q:>20} uHz d={d}  text='{fmt_text(q, d):>12}'  7seg='{display_to_string(u, dg, o)}'")
