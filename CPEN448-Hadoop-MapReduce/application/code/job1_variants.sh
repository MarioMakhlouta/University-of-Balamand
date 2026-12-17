#!/usr/bin/env bash
# COMBINER EXPERIMENT: run Job 1 twice (with / without combiner) and print the counters
# that prove what the combiner does. Run on the Dataproc master.
# Usage: bash job1_variants.sh <hdfs_input_dir> [reducers]
set -euo pipefail
IN="$1"; R="${2:-8}"
cd "$(cd "$(dirname "$0")" && pwd)"
JAR="$(ls /usr/lib/hadoop*/hadoop-streaming*.jar /usr/lib/hadoop-mapreduce/hadoop-streaming*.jar 2>/dev/null | head -1)"

run() {  # $1=label  $2...=extra streaming args
  local label="$1"; shift
  hdfs dfs -rm -r -f -skipTrash "/tfidf/exp_$label" >/dev/null 2>&1 || true
  local t0=$(date +%s)
  hadoop jar "$JAR" -D mapreduce.job.name="exp-$label" -D mapreduce.job.reduces="$R" \
    -files job1_map.py,job1_reduce.py \
    -mapper "python3 job1_map.py" -reducer "python3 job1_reduce.py" "$@" \
    -input "$IN" -output "/tfidf/exp_$label" 2>&1 | tee "exp_$label.log" >/dev/null
  echo "=== $label : $(( $(date +%s) - t0 )) s ==="
  grep -E "Map input records|Map output records|Map output bytes|Combine input records|Combine output records|Reduce shuffle bytes|Reduce input records|Launched map tasks|Data-local map tasks|Rack-local map tasks" "exp_$label.log" || true
}

run nocombiner
run combiner -combiner "python3 job1_reduce.py"
echo "Compare 'Reduce shuffle bytes' and 'Reduce input records' between the two runs."
