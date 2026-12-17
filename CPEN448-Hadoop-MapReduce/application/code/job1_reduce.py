#!/usr/bin/env python3
"""
JOB 1 - REDUCER (and COMBINER): sum the counts for each term@doc key
--------------------------------------------------------------------
Input  (stdin) : <term>@<doc_id>\t<count>      sorted by key (Hadoop's shuffle/sort)
Output (stdout): <term>@<doc_id>\t<total_count>

The same script is used as combiner and reducer. That is only legal because
addition is associative and commutative, and the output format equals the
input format. A combiner must never change the record format.
"""
import sys


def main():
    current, total = None, 0
    for line in sys.stdin:
        key, _, value = line.rstrip("\n").partition("\t")
        value = int(value)
        if key == current:
            total += value
        else:
            if current is not None:
                sys.stdout.write(f"{current}\t{total}\n")
            current, total = key, value
    if current is not None:
        sys.stdout.write(f"{current}\t{total}\n")


if __name__ == "__main__":
    main()
