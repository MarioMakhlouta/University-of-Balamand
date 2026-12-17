#!/usr/bin/env python3
"""
Synthetic corpus generator (Zipf-distributed vocabulary, topic-structured documents).

Why synthetic? It gives a corpus of ANY size, reproducibly (seed), with no downloads,
so the scaling experiment (1 -> 2 -> 4 workers) compares like with like.
Real text is used separately (fetch_gutenberg.py) for the search demo.

Output: <out>/part-00000.txt ... ; every line is   <doc_id>\t<text>
        A document spans many consecutive lines (so Job 1 really aggregates).
        <out>/corpus_meta.txt  contains  docs=<N>  words=<W>  bytes=<B>

Usage:  python3 gen_corpus.py --out data/synth_50mb --size-mb 50 --shards 2
Requires numpy.
"""
import argparse
import os

import numpy as np

SYLL = ["ka", "to", "mi", "ra", "ne", "so", "lu", "vi", "da", "pe", "go", "hu",
        "zi", "bo", "fa", "re", "ti", "no", "sa", "ke", "mu", "la", "po", "vu"]


def make_vocab(v, rng):
    """v distinct pseudo-words built from syllables (readable, letters only)."""
    words, seen = [], set()
    while len(words) < v:
        k = int(rng.integers(2, 5))
        w = "".join(SYLL[i] for i in rng.integers(0, len(SYLL), k))
        if w not in seen:
            seen.add(w)
            words.append(w)
    return np.array(words)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--size-mb", type=float, required=True, help="approximate total size")
    ap.add_argument("--shards", type=int, default=4)
    ap.add_argument("--vocab", type=int, default=50000)
    ap.add_argument("--topics", type=int, default=200)
    ap.add_argument("--words-per-line", type=int, default=100)
    ap.add_argument("--seed", type=int, default=42)
    a = ap.parse_args()

    rng = np.random.default_rng(a.seed)
    vocab = make_vocab(a.vocab, rng)
    ranks = np.arange(1, a.vocab + 1, dtype=np.float64)
    p = 1.0 / ranks            # Zipf with exponent 1
    p /= p.sum()
    cdf = np.cumsum(p)
    topic_words = [rng.choice(a.vocab, size=300, replace=False) for _ in range(a.topics)]

    os.makedirs(a.out, exist_ok=True)
    target_bytes = int(a.size_mb * 1024 * 1024)
    per_shard = target_bytes // a.shards
    doc_id, total_words, total_bytes = 0, 0, 0

    for s in range(a.shards):
        shard_bytes = 0
        path = os.path.join(a.out, f"part-{s:05d}.txt")
        with open(path, "w", encoding="utf-8") as fh:
            while shard_bytes < per_shard:
                doc = f"doc{doc_id:08d}"
                doc_id += 1
                n_lines = int(rng.integers(20, 400))
                topic = topic_words[int(rng.integers(0, a.topics))]
                for _ in range(n_lines):
                    wpl = a.words_per_line
                    idx = np.searchsorted(cdf, rng.random(wpl))
                    idx = np.minimum(idx, a.vocab - 1)
                    mask = rng.random(wpl) < 0.30          # 30% from the document's topic
                    idx[mask] = topic[rng.integers(0, len(topic), int(mask.sum()))]
                    line = f"{doc}\t{' '.join(vocab[idx])}\n"
                    fh.write(line)
                    shard_bytes += len(line)
                    total_words += wpl
        total_bytes += shard_bytes
        print(f"wrote {path} ({shard_bytes / 1e6:.1f} MB)")

    with open(os.path.join(a.out, "corpus_meta.txt"), "w") as fh:
        fh.write(f"docs={doc_id}\nwords={total_words}\nbytes={total_bytes}\n")
    print(f"docs={doc_id} words={total_words} bytes={total_bytes}")


if __name__ == "__main__":
    main()
