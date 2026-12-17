#!/usr/bin/env python3
"""
JOB 3 - MAPPER: re-key by term (build postings)
-----------------------------------------------
Input  : <term>@<doc_id>\t<tf>\t<n>
Output : <term>\t<doc_id>\t<tf>\t<n>
"""
import sys


def main():
    for line in sys.stdin:
        key, _, rest = line.rstrip("\n").partition("\t")
        term, sep, doc = key.rpartition("@")
        if not sep:
            continue
        sys.stdout.write(f"{term}\t{doc}\t{rest}\n")


if __name__ == "__main__":
    main()
