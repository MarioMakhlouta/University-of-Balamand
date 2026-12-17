#!/usr/bin/env python3
"""
JOB 1 - MAPPER: term@doc counting
---------------------------------
Input  (stdin) : one line per record, format  <doc_id>\t<text>
                 (a document may span MANY lines, all sharing the same doc_id)
Output (stdout): <term>@<doc_id>\t1        (one record per token occurrence)

Why emit a "1" per token instead of counting inside the mapper?
  We WANT a large map output so the effect of the COMBINER is measurable
  (see counters "Combine input records" vs "Combine output records").
  Counting inside the mapper is the "in-mapper combining" optimisation; it is
  discussed in the guide as an extension.
"""
import re
import sys

STOP = frozenset("""
a about after all also an and any are as at be been but by can could did do
for from had has have he her his i if in into is it its may more most my no
not of on one or our she so some than that the their them then there these
they this to was we were what when which who will with would you your
""".split())

TOKEN = re.compile(r"[a-z]{2,}")


def main():
    for line in sys.stdin:
        parts = line.rstrip("\n").split("\t", 1)
        if len(parts) != 2:
            continue  # malformed record: skip (and, in real life, count it)
        doc, text = parts
        for word in TOKEN.findall(text.lower()):
            if word in STOP:
                continue
            sys.stdout.write(f"{word}@{doc}\t1\n")


if __name__ == "__main__":
    main()
