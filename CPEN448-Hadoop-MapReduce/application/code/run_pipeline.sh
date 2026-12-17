#!/usr/bin/env bash
# Run the 3 chained Hadoop Streaming jobs ON THE DATAPROC MASTER NODE.
#
# Usage: bash run_pipeline.sh <hdfs_input_dir> <hdfs_output_base> <total_docs> [reducers] [topk]
# Example: bash run_pipeline.sh /tfidf/input /tfidf/out_run1 128 6
#
# Output dirs: <base>/job1 (term@doc counts), <base>/job2 (with doc length), <base>/job3 (final index)
# Each job prints its wall time; the totals are appended to results.csv by bench_once.sh.
set -euo pipefail
IN="$1"; BASE="$2"; export TOTAL_DOCS="$3"; R="${4:-6}"; TOPK="${5:-20}"
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

# Find the streaming jar (path differs between images)
JAR="$(ls /usr/lib/hadoop*/hadoop-streaming*.jar /usr/lib/hadoop-mapreduce/hadoop-streaming*.jar 2>/dev/null | head -1)"
[ -n "$JAR" ] || { echo "hadoop-streaming jar not found"; exit 1; }

hdfs dfs -rm -r -f -skipTrash "$BASE" >/dev/null 2>&1 || true
now() { date +%s; }
T0=$(now)

echo "=== JOB 1: count term@doc (with combiner) ==="
hadoop jar "$JAR" \
  -D mapreduce.job.name="tfidf-1-count" \
  -D mapreduce.job.reduces="$R" \
  -files job1_map.py,job1_reduce.py \
  -mapper   "python3 job1_map.py" \
  -combiner "python3 job1_reduce.py" \
  -reducer  "python3 job1_reduce.py" \
  -input "$IN" -output "$BASE/job1"
T1=$(now)

echo "=== JOB 2: document length (custom partitioner on doc id) ==="
hadoop jar "$JAR" \
  -D mapreduce.job.name="tfidf-2-doclen" \
  -D mapreduce.job.reduces="$R" \
  -D stream.num.map.output.key.fields=2 \
  -D mapreduce.partition.keypartitioner.options=-k1,1 \
  -files job2_map.py,job2_reduce.py \
  -mapper  "python3 job2_map.py" \
  -reducer "python3 job2_reduce.py" \
  -partitioner org.apache.hadoop.mapred.lib.KeyFieldBasedPartitioner \
  -input "$BASE/job1" -output "$BASE/job2"
T2=$(now)

echo "=== JOB 3: DF, IDF, TF-IDF, top-K postings ==="
hadoop jar "$JAR" \
  -D mapreduce.job.name="tfidf-3-index" \
  -D mapreduce.job.reduces="$R" \
  -files job3_map.py,job3_reduce.py \
  -cmdenv TOTAL_DOCS="$TOTAL_DOCS" -cmdenv TOPK="$TOPK" \
  -mapper  "python3 job3_map.py" \
  -reducer "python3 job3_reduce.py" \
  -input "$BASE/job2" -output "$BASE/job3"
T3=$(now)

echo "TIMES_SECONDS job1=$((T1-T0)) job2=$((T2-T1)) job3=$((T3-T2)) total=$((T3-T0))"
