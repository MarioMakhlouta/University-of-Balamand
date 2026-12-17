#!/usr/bin/env python3
"""
SINGLE-MACHINE BASELINE: the same TF-IDF index, computed in one Python process.

Purpose: (1) correctness oracle - its output must equal the MapReduce output;
         (2) evidence for question (a) "why can't one machine process big data?"
             It reports wall time and peak memory, and it may simply run out
             of memory on large inputs. THAT is a result, not a failure.

Usage:  python3 baseline_tfidf.py <corpus_dir_or_file> <out_file> [TOPK]
Output format is identical to job3_reduce.py (sorted by term).
"""
import glob
import math
import os
import re
import resource
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from job1_map import STOP, TOKEN  # reuse identical tokenisation


def main():
    src, out_path = sys.argv[1], sys.argv[2]
    topk = int(sys.argv[3]) if len(sys.argv) > 3 else 20
    files = sorted(glob.glob(os.path.join(src, "*"))) if os.path.isdir(src) else [src]

    t0 = time.time()
    counts = {}  # (term, doc) -> tf
    doc_len = {}  # doc -> n
    for path in files:
        with open(path, encoding="utf-8", errors="replace") as fh:
            for line in fh:
                parts = line.rstrip("\n").split("\t", 1)
                if len(parts) != 2:
                    continue
                doc, text = parts
                for w in TOKEN.findall(text.lower()):
                    if w in STOP:
                        continue
                    counts[(w, doc)] = counts.get((w, doc), 0) + 1
                    doc_len[doc] = doc_len.get(doc, 0) + 1
    t_count = time.time() - t0

    N = len(doc_len)
    postings = {}
    for (w, doc), tf in counts.items():
        postings.setdefault(w, []).append((doc, tf))
    del counts

    with open(out_path, "w", encoding="utf-8") as out:
        for term in sorted(postings):
            plist = postings[term]
            df = len(plist)
            idf = math.log((1 + N) / (1 + df)) + 1.0
            scored = [(tf / doc_len[doc] * idf, doc) for doc, tf in plist]
            scored.sort(key=lambda x: (-round(x[0], 6), x[1]))
            top = ",".join(f"{d}:{s:.6f}" for s, d in scored[:topk])
            out.write(f"{term}\t{df}\t{top}\n")

    total = time.time() - t0
    peak_mb = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024  # Linux: KB
    print(f"docs={N} terms={len(postings)} count_s={t_count:.1f} total_s={total:.1f} "
          f"peak_mem_mb={peak_mb:.0f}", file=sys.stderr)


if __name__ == "__main__":
    main()
