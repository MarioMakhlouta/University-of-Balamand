#!/usr/bin/env python3
"""
Turn results.csv into the two figures for the report/slides.
Usage: python3 plot_results.py results.csv [out_prefix]

Expected labels (any others are ignored in the speed-up plot):
  w2, w3, w4, ...    MapReduce runs on N workers, SAME input
  baseline           single-machine run: put workers=1 and total_s = its wall time
Figure 1: runtime vs workers (stacked per job)   Figure 2: speed-up vs ideal
"""
import csv
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def main():
    path = sys.argv[1]
    prefix = sys.argv[2] if len(sys.argv) > 2 else "fig"
    rows = [r for r in csv.DictReader(open(path)) if r["label"].startswith("w")]
    rows.sort(key=lambda r: int(r["workers"]))
    if not rows:
        sys.exit("no rows with labels w2, w3, ... found")
    ws = [int(r["workers"]) for r in rows]
    j1 = [float(r["job1_s"]) for r in rows]
    j2 = [float(r["job2_s"]) for r in rows]
    j3 = [float(r["job3_s"]) for r in rows]
    tot = [float(r["total_s"]) for r in rows]

    fig, ax = plt.subplots(figsize=(6, 4))
    x = range(len(ws))
    ax.bar(x, j1, label="Job 1 count")
    ax.bar(x, j2, bottom=j1, label="Job 2 doc length")
    ax.bar(x, j3, bottom=[a + b for a, b in zip(j1, j2)], label="Job 3 index")
    ax.set_xticks(list(x), [f"{w} workers" for w in ws])
    ax.set_ylabel("seconds")
    ax.set_title("Pipeline runtime vs cluster size")
    ax.legend()
    fig.tight_layout()
    fig.savefig(f"{prefix}_runtime.png", dpi=200)

    fig, ax = plt.subplots(figsize=(5, 4))
    base = tot[0]
    ax.plot(ws, [base / t for t in tot], "o-", label="measured")
    ax.plot(ws, [w / ws[0] for w in ws], "--", label="ideal (linear)")
    ax.set_xlabel("workers")
    ax.set_ylabel(f"speed-up vs {ws[0]} workers")
    ax.set_title("Speed-up")
    ax.legend()
    fig.tight_layout()
    fig.savefig(f"{prefix}_speedup.png", dpi=200)
    print("wrote", f"{prefix}_runtime.png", f"{prefix}_speedup.png")


if __name__ == "__main__":
    main()
