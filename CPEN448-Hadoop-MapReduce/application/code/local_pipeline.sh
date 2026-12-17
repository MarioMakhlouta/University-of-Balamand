#!/usr/bin/env bash
# Simulate the 3 chained MapReduce jobs on ONE machine with Unix pipes.
#   map | sort | (combine) | reduce   ==   Hadoop's map -> shuffle/sort -> reduce
# Use it to debug your mapper/reducer logic BEFORE paying for a cluster.
#
# Usage: ./local_pipeline.sh <corpus_dir> <total_docs> <out_file> [topk]
set -euo pipefail
export LC_ALL=C                      # byte-wise sort order == Hadoop's Text ordering
SRC="$1"; export TOTAL_DOCS="$2"; OUT="$3"; export TOPK="${4:-20}"
HERE="$(cd "$(dirname "$0")" && pwd)"

cat "$SRC"/part-* \
 | python3 "$HERE/job1_map.py"   | sort | python3 "$HERE/job1_reduce.py" \
 | python3 "$HERE/job2_map.py"   | sort | python3 "$HERE/job2_reduce.py" 2>/dev/null \
 | python3 "$HERE/job3_map.py"   | sort | python3 "$HERE/job3_reduce.py" \
 | sort > "$OUT"
echo "wrote $OUT ($(wc -l < "$OUT") terms)"
