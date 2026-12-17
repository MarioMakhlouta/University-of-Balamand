#!/usr/bin/env python3
"""
JOB 2 - REDUCER: compute document length n for every term occurrence
--------------------------------------------------------------------
Input  : <doc_id>\t<term>\t<tf>     grouped by doc_id (partitioner) and sorted by (doc_id, term)
Output : <term>@<doc_id>\t<tf>\t<n>   where n = total counted tokens of that document

Design note: to emit n next to every term we must see the whole document first,
so each document's terms are buffered in memory. Memory per reducer is bounded
by the largest vocabulary of ONE document (small), never by the corpus. If a
single document could be huge you would use the "order inversion" pattern
instead (emit a special key that sorts first and carries n).

Also demonstrates a Hadoop *counter* from Streaming: writing
    reporter:counter:<group>,<name>,<amount>
to stderr increments a global counter. We count distinct documents so the
counter can be checked against the corpus manifest (TOTAL_DOCS).
"""
import sys


def flush(doc, buffered, out):
    n = sum(tf for _, tf in buffered)
    for term, tf in buffered:
        out.write(f"{term}@{doc}\t{tf}\t{n}\n")
    sys.stderr.write("reporter:counter:tfidf,documents,1\n")


def main():
    out = sys.stdout
    current, buffered = None, []
    for line in sys.stdin:
        fields = line.rstrip("\n").split("\t")
        if len(fields) != 3:
            continue
        doc, term, tf = fields[0], fields[1], int(fields[2])
        if doc != current:
            if current is not None:
                flush(current, buffered, out)
            current, buffered = doc, []
        buffered.append((term, tf))
    if current is not None:
        flush(current, buffered, out)


if __name__ == "__main__":
    main()
