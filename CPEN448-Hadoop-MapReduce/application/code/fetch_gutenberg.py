#!/usr/bin/env python3
"""
Download real books from Project Gutenberg and convert them to the corpus format
(<doc_id>\t<line of text>), one output file. Used for the SEARCH demo (real words).

Be polite to the server: this script sleeps between requests. Keep the number of
books modest (a few hundred). Gutenberg asks bulk users to use mirrors/rsync.

Usage:  python3 fetch_gutenberg.py --out data/gutenberg --ids 1342 84 11 98 2701 ...
        python3 fetch_gutenberg.py --out data/gutenberg --count 300     # first IDs 1..N (missing ones skipped)
"""
import argparse
import os
import re
import time
import urllib.error
import urllib.request

START = re.compile(r"\*\*\* ?START OF (THE|THIS) PROJECT GUTENBERG EBOOK.*\*\*\*", re.I)
END = re.compile(r"\*\*\* ?END OF (THE|THIS) PROJECT GUTENBERG EBOOK", re.I)
URLS = ["https://www.gutenberg.org/cache/epub/{id}/pg{id}.txt",
        "https://www.gutenberg.org/files/{id}/{id}-0.txt"]


def fetch(book_id):
    for pattern in URLS:
        try:
            req = urllib.request.Request(pattern.format(id=book_id),
                                         headers={"User-Agent": "cpen448-student-project"})
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.read().decode("utf-8", errors="replace")
        except (urllib.error.HTTPError, urllib.error.URLError):
            continue
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--ids", nargs="*", type=int)
    ap.add_argument("--count", type=int, default=0)
    ap.add_argument("--delay", type=float, default=1.0)
    a = ap.parse_args()
    ids = a.ids or list(range(1, a.count + 1))
    os.makedirs(a.out, exist_ok=True)
    docs, total_bytes = 0, 0
    with open(os.path.join(a.out, "part-00000.txt"), "w", encoding="utf-8") as fh:
        for bid in ids:
            text = fetch(bid)
            time.sleep(a.delay)
            if not text:
                print(f"skip {bid}")
                continue
            m_start, m_end = START.search(text), END.search(text)
            body = text[m_start.end():m_end.start()] if (m_start and m_end) else text
            wrote = False
            for line in body.splitlines():
                line = line.strip().replace("\t", " ")
                if line:
                    out = f"pg{bid}\t{line}\n"
                    fh.write(out)
                    total_bytes += len(out)
                    wrote = True
            if wrote:
                docs += 1
                print(f"ok   pg{bid}")
    with open(os.path.join(a.out, "corpus_meta.txt"), "w") as fh:
        fh.write(f"docs={docs}\nbytes={total_bytes}\n")
    print(f"docs={docs} bytes={total_bytes}")


if __name__ == "__main__":
    main()
