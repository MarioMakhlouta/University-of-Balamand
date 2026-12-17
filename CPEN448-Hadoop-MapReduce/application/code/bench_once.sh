#!/usr/bin/env bash
# One benchmark data point. Run on the Dataproc master.
# Usage: bash bench_once.sh <label> <hdfs_input_dir> <total_docs> [reducers]
# Appends a row to results.csv:  label,workers,input_bytes,job1_s,job2_s,job3_s,total_s,reducers
set -euo pipefail
LABEL="$1"; IN="$2"; N="$3"; R="${4:-6}"
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE"

WORKERS=$(yarn node -list 2>/dev/null | grep -c RUNNING || true)
BYTES=$(hdfs dfs -du -s "$IN" | awk '{print $1}')
LOG="run_${LABEL}.log"

bash run_pipeline.sh "$IN" "/tfidf/out_${LABEL}" "$N" "$R" 2>&1 | tee "$LOG"
T=$(grep TIMES_SECONDS "$LOG" | tail -1)
J1=$(echo "$T" | sed -E 's/.*job1=([0-9]+).*/\1/'); J2=$(echo "$T" | sed -E 's/.*job2=([0-9]+).*/\1/')
J3=$(echo "$T" | sed -E 's/.*job3=([0-9]+).*/\1/'); TT=$(echo "$T" | sed -E 's/.*total=([0-9]+).*/\1/')

[ -f results.csv ] || echo "label,workers,input_bytes,job1_s,job2_s,job3_s,total_s,reducers" > results.csv
echo "$LABEL,$WORKERS,$BYTES,$J1,$J2,$J3,$TT,$R" >> results.csv
echo "--- results.csv ---"; cat results.csv
