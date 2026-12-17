#!/usr/bin/env python3
"""
JOB 2 - MAPPER: re-key by document
----------------------------------
Input  : <term>@<doc_id>\t<tf>
Output : <doc_id>\t<term>\t<tf>

Hadoop Streaming is told (stream.num.map.output.key.fields=2) that the KEY is
the first TWO tab-separated fields: (doc_id, term).
  * Sorting uses the whole key  -> terms arrive sorted inside each document
  * A custom partitioner (-k1,1) uses ONLY doc_id -> all terms of one document
    go to the same reducer.
This is the "secondary sort" pattern (partition on part of the key, sort on all).
"""
import sys


def main():
    for line in sys.stdin:
        key, _, tf = line.rstrip("\n").partition("\t")
        term, sep, doc = key.rpartition("@")
        if not sep:
            continue
        sys.stdout.write(f"{doc}\t{term}\t{tf}\n")


if __name__ == "__main__":
    main()
