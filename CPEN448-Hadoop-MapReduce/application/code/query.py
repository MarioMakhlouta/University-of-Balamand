#!/usr/bin/env python3
"""
Tiny search engine on top of the index produced by Job 3.

Usage:  python3 query.py <index_file_or_dir> <word> [<word> ...] [--top 10]
Scans the index once (streaming, constant memory), keeps only the query terms,
and ranks documents by the SUM of their TF-IDF scores for the query words.
"""
import glob
import os
import sys


def main():
    args = sys.argv[1:]
    top = 10
    if "--top" in args:
        i = args.index("--top")
        top = int(args[i + 1])
        del args[i:i + 2]
    src, words = args[0], {w.lower() for w in args[1:]}
    files = sorted(glob.glob(os.path.join(src, "part-*"))) if os.path.isdir(src) else [src]

    scores, dfs = {}, {}
    for path in files:
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                term, _, rest = line.partition("\t")
                if term not in words:
                    continue
                df, _, postings = rest.rstrip("\n").partition("\t")
                dfs[term] = int(df)
                for p in postings.split(","):
                    doc, _, s = p.rpartition(":")
                    scores[doc] = scores.get(doc, 0.0) + float(s)

    print("document frequency:", dfs or "(no query term found)")
    for rank, (doc, s) in enumerate(sorted(scores.items(), key=lambda x: -x[1])[:top], 1):
        print(f"{rank:>2}. {doc:<14} {s:.5f}")


if __name__ == "__main__":
    main()
