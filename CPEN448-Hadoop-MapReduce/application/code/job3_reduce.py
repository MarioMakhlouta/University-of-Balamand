#!/usr/bin/env python3
"""
JOB 3 - REDUCER: document frequency, IDF, TF-IDF, top-K postings per term
-------------------------------------------------------------------------
Environment (passed with -cmdenv):
  TOTAL_DOCS  number of documents in the corpus (N)   [required]
  TOPK        postings kept per term                   [default 20]

Input  : <term>\t<doc_id>\t<tf>\t<n>        sorted by term
Output : <term>\t<df>\t<doc1>:<score1>,<doc2>:<score2>,...   (best K, descending)

Formulas (identical to scikit-learn's smooth IDF so results can be cross-checked):
  tf    = count(term in doc) / n
  idf   = ln((1 + N) / (1 + df)) + 1
  score = tf * idf

Skew warning: a term such as "said" appears in a large fraction of documents,
so ONE reducer receives a huge posting list for it. Look for this reducer in the
YARN UI: it is the straggler. This is the classic MapReduce data-skew problem.
"""
import math
import os
import sys

N = int(os.environ["TOTAL_DOCS"])
TOPK = int(os.environ.get("TOPK", "20"))


def flush(term, postings, out):
    df = len(postings)
    idf = math.log((1 + N) / (1 + df)) + 1.0
    scored = [(tf / n * idf, doc) for doc, tf, n in postings]
    scored.sort(key=lambda x: (-round(x[0], 6), x[1]))  # deterministic tie-break
    top = ",".join(f"{doc}:{score:.6f}" for score, doc in scored[:TOPK])
    out.write(f"{term}\t{df}\t{top}\n")


def main():
    out = sys.stdout
    current, postings = None, []
    for line in sys.stdin:
        f = line.rstrip("\n").split("\t")
        if len(f) != 4:
            continue
        term, doc, tf, n = f[0], f[1], int(f[2]), int(f[3])
        if term != current:
            if current is not None:
                flush(current, postings, out)
            current, postings = term, []
        postings.append((doc, tf, n))
    if current is not None:
        flush(current, postings, out)


if __name__ == "__main__":
    main()
