#!/usr/bin/env python3
"""
Compare two TF-IDF index files (e.g. MapReduce output vs single-machine baseline).
Both are sorted by term first, so order does not matter. Scores are compared
with a small tolerance. Exit code 0 = identical, 1 = differences found.

Usage: python3 validate.py <fileA> <fileB>
"""
import sys


def load(path):
    index = {}
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            term, df, postings = line.rstrip("\n").split("\t")
            index[term] = (int(df), [(p.rsplit(":", 1)[0], float(p.rsplit(":", 1)[1]))
                                     for p in postings.split(",") if p])
    return index


def main():
    a, b = load(sys.argv[1]), load(sys.argv[2])
    bad = 0
    if a.keys() != b.keys():
        print(f"term sets differ: only-A={len(a.keys() - b.keys())} only-B={len(b.keys() - a.keys())}")
        bad += 1
    for term in a.keys() & b.keys():
        (dfa, pa), (dfb, pb) = a[term], b[term]
        if dfa != dfb or len(pa) != len(pb) or any(
                da != db or abs(sa - sb) > 1e-5 for (da, sa), (db, sb) in zip(pa, pb)):
            bad += 1
            if bad <= 5:
                print(f"mismatch for term {term!r}")
    print("IDENTICAL" if bad == 0 else f"{bad} problem(s)")
    sys.exit(0 if bad == 0 else 1)


if __name__ == "__main__":
    main()
