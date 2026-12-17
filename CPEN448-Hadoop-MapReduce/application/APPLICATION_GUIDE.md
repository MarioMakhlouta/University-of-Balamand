# Application Guide: "Scalability & Fault-Tolerance Lab"
### A 3-job MapReduce TF-IDF search-index pipeline on Google Cloud Dataproc

CPEN448 – Cloud Computing and Big Data · Topic 9: Hadoop and MapReduce
Everything in this guide is meant to be *run by you*, so that every claim in your report is backed by something you measured.

> **Honest status note.** The Python code was tested on a local simulation (`map | sort | reduce`) and its output is **identical** to a single-machine reference implementation (`validate.py` → `IDENTICAL`). The Dataproc commands follow Google's and Apache's documentation, but **they could not be executed from where this guide was written**, so expect to fix small things (a flag name, a path, a quota). Section 14 lists the most likely ones. Do a dry run well before 20 Nov.

---

## 0. Table of contents
1. What you are building and why
2. Learning goals mapped to the four exam questions
3. Architecture of the pipeline
4. Prerequisites and cost control
5. Folder layout and the code files
6. Step 1 – Develop and test locally (free)
7. Step 2 – Create the Dataproc cluster
8. Step 3 – Load data into HDFS
9. Experiment E1–E3 – Looking inside HDFS (question c)
10. Step 4 – Run the pipeline
11. Experiment E4 – Scaling (question a)
12. Experiment E5 – Killing a node mid-job (questions b, c)
13. Experiment E6–E7 – Combiner, skew, baseline (question b)
14. Search demo, results, clean-up, troubleshooting
15. Team split and timeline
16. Extensions (if you have time)

---

## 1. What you are building and why

**The product:** a mini search engine. Given a corpus of documents, MapReduce builds an **inverted index with TF-IDF scores**, i.e. for every word, the list of documents where it matters most. A tiny script (`query.py`) then answers queries like `python3 query.py index.txt kamu lusi` using that index.

**Why this and not word-count:** word-count is one job with no interesting design decisions. This pipeline has:

| Feature | Where | What it teaches |
|---|---|---|
| Chained jobs (output of one is input of next) | Jobs 1→2→3 | How real pipelines are composed; why MapReduce writes to disk between stages |
| Combiner | Job 1 | Reduces shuffle traffic (measurable!) |
| Custom partitioner + composite key ("secondary sort") | Job 2 | How the shuffle really routes keys |
| Hadoop counters | Job 2 | Cross-task global statistics |
| Skewed keys | Job 3 | Why "the slowest reducer" decides job time |
| Single-machine baseline | `baseline_tfidf.py` | Concrete evidence for "why can't one machine do it?" |
| Scaling + fault injection | Sections 11–12 | Evidence for data locality, replication, re-execution |

**What this lab is not:** it is not a production search engine, and the synthetic corpus is not real language. Say so in the report. The point is the *system behaviour*, not the search quality.

---

## 2. Learning goals mapped to the four questions

| Question in the assignment | Evidence this lab produces |
|---|---|
| (a) Why can't one machine process big data? | E4 scaling chart + E7 baseline (time grows, memory hits the wall, may crash with out-of-memory) |
| (b) How do map / shuffle / reduce work? | The 3 jobs; counters (`Map output records` vs `Reduce input records`), combiner experiment E6, partitioner in Job 2 |
| (c) How does HDFS store and replicate large files? | E1 (`fsck` shows blocks, replicas, nodes, racks), E2 (block size → number of map tasks), E3 (replication factor vs disk use), E5 (re-replication after node death) |
| (d) How did Google's papers lead to Hadoop? | Not measured here, but the lab maps 1:1 onto GFS→HDFS and MapReduce→Hadoop MR; mention this in the discussion |

---

## 3. Architecture

```
 corpus (docid<TAB>text lines)                         Dataproc cluster (YARN + HDFS)
        │ hdfs dfs -put                       ┌──────────────────────────────────────────┐
        ▼                                     │ master:  NameNode, ResourceManager       │
  ┌───────────┐  JOB 1                        │ workers: DataNode + NodeManager (x N)    │
  │   HDFS    │  map:  emit  term@doc → 1     └──────────────────────────────────────────┘
  │ blocks    │  combine+reduce: sum          output: term@doc <TAB> tf
  │ 128 MB x3 │        │
  └───────────┘        ▼ JOB 2   map: re-key  doc,term → tf
                                 partition on doc only (-k1,1) / sort on (doc,term)
                                 reduce: n = tokens in doc;  term@doc <TAB> tf <TAB> n
                       ▼ JOB 3   map: re-key by term
                                 reduce: df, idf = ln((1+N)/(1+df))+1, score = tf/n * idf
                                 keep top-K docs   →   term <TAB> df <TAB> doc:score,...
                       ▼
                    index  ──►  query.py (search demo)
```

Why three jobs? Each job can only do **one** group-by. Job 1 groups by *(term, doc)*, Job 2 by *doc* (needs the document length), Job 3 by *term* (needs document frequency). Spark could do this in one program in memory; MapReduce must write to HDFS between jobs. That is the trade-off you will discuss in the report.

---

## 4. Prerequisites and cost control

**You need**
- A Google Cloud account with billing/credits and a project (you said you have credits).
- **Cloud Shell** (the terminal icon in the GCP console). It already has `gcloud`, Python 3 and `git`. This is the easiest place to run everything. No local installation needed.
- Python 3 + `numpy` + `matplotlib` on your own laptop only if you want to do Section 6 locally (Anaconda already has them).

**Check your quota before you start** (new/trial accounts often have low CPU limits):
```bash
gcloud compute regions describe us-central1 | grep -B1 -A2 '"CPUS"'
```
The default cluster uses 1 master + 3 workers of `e2-standard-2` = 8 vCPUs. The scaling experiment goes up to 6 workers = 14 vCPUs. If your quota is lower, scale to 4 workers instead of 6 and say so in the report.

**Cost discipline (non-negotiable)**
1. The cluster is created with `--delete-max-idle=60m --delete-max-age=8h`, so it deletes itself even if you forget.
2. Still run `delete_cluster.sh` the moment you finish a session.
3. HDFS data **dies with the cluster**. Copy anything you want to keep (results, logs) out with `gcloud storage cp` or `gcloud compute scp` before deleting.
4. At list prices a 7-node `e2-standard-2` cluster is roughly under one US dollar per hour including the Dataproc fee (approximate; check the pricing calculator). A full set of experiments is a few hours. Total: a few dollars, far below typical trial credit.
5. Set a **budget alert** in Billing → Budgets & alerts (for example 20% of your credit).

---

## 5. Folder layout and the code files

```
application/
├── APPLICATION_GUIDE.md          ← this file
└── code/
    ├── env.sh                    edit once: project id, region, cluster name, sizes
    ├── gen_corpus.py             synthetic Zipf corpus of any size (needs numpy)
    ├── fetch_gutenberg.py        real books → corpus format (for the search demo)
    ├── job1_map.py / job1_reduce.py     term@doc counting (reducer is also the combiner)
    ├── job2_map.py / job2_reduce.py     document length, custom partitioner, counter
    ├── job3_map.py / job3_reduce.py     DF, IDF, TF-IDF, top-K postings
    ├── baseline_tfidf.py         single-machine oracle + memory/time report
    ├── validate.py               compares two index files
    ├── query.py                  tiny search over the index
    ├── local_pipeline.sh         whole pipeline with Unix pipes (no Hadoop)
    ├── create_cluster.sh / delete_cluster.sh
    ├── run_pipeline.sh           the 3 chained Hadoop Streaming jobs
    ├── bench_once.sh             one timed run → appends to results.csv
    ├── job1_variants.sh          combiner on/off experiment
    ├── fault_inject.sh           stop/start DataNode+NodeManager on a worker
    └── plot_results.py           results.csv → runtime and speed-up figures
```

**Data format everywhere:** one line = `doc_id<TAB>text`. A document spans many consecutive lines with the same `doc_id`. This is deliberate: it makes Job 1 genuinely aggregate across lines and lets us generate big inputs without millions of tiny files (HDFS is bad at small files, which is itself a talking point).

---

## 6. Step 1 – Develop and test locally (free, 10 minutes)

Do this first. It finds 90% of bugs without spending a cent.

```bash
cd application/code
python3 gen_corpus.py --out data/synth_20mb --size-mb 20 --shards 2 --vocab 20000
N=$(grep docs= data/synth_20mb/corpus_meta.txt | cut -d= -f2)

bash local_pipeline.sh data/synth_20mb $N mr.txt          # MapReduce logic via pipes
python3 baseline_tfidf.py data/synth_20mb base.txt        # single-process reference
python3 validate.py mr.txt base.txt                       # must print IDENTICAL
python3 query.py mr.txt "$(head -1 mr.txt | cut -f1)" --top 5
```
(On Windows use WSL or Cloud Shell; the scripts are bash.)

**Why `local_pipeline.sh` is a faithful model of Hadoop:** `mapper | sort | reducer` is exactly the contract of Hadoop Streaming: the framework sorts map output by key and hands each reducer its keys in sorted order. If your reducer works with `sort`, it works in Hadoop.

**Read the code now** (all files are short and heavily commented). You must be able to explain, in one sentence each: why Job 1's reducer can also be the combiner; why Job 2 uses two key fields but partitions on one; why `LC_ALL=C` is set in the local script.

---

## 7. Step 2 – Create the Dataproc cluster

In **Cloud Shell**:
```bash
git clone <your repo>    # or upload the code/ folder with the Cloud Shell menu (⋮ → Upload)
cd code
nano env.sh              # set PROJECT_ID (gcloud projects list)
source env.sh
bash create_cluster.sh   # takes ~2-3 minutes
```

What the script does and why (read it, you will be asked):
- enables the Dataproc, Compute and Storage APIs and creates a bucket for backups;
- creates a cluster with 1 master + `WORKERS=3` workers;
- sets **`dfs.replication=3`** explicitly (Dataproc has historically defaulted to 2);
- sets **`dfs.namenode.heartbeat.recheck-interval=30000`** so a dead DataNode is detected in ~90 s instead of ~10.5 min (timeout = 2 × recheck-interval + 10 × heartbeat(3 s));
- sets **`yarn.nm.liveness-monitor.expiry-interval-ms=60000`** so YARN stops waiting on a dead NodeManager after 60 s instead of 10 min;
- enables the **Component Gateway**, which gives you clickable web UIs (YARN ResourceManager, HDFS NameNode, MapReduce JobHistory) under *Dataproc → Clusters → your cluster → Web Interfaces*. **Take screenshots of these during the experiments**; they are your best figures.

Why ≥ 3 workers? Replication factor 3 needs 3 distinct DataNodes. And to *see* re-replication after a failure (E5) you need **4**, otherwise the lost replica has nowhere to go.

Copy the code to the master and log in:
```bash
gcloud compute scp --recurse . ${CLUSTER}-m:~/code --zone=$ZONE
gcloud compute ssh ${CLUSTER}-m --zone=$ZONE
# --- now on the master node ---
cd ~/code
sudo apt-get update -qq && sudo apt-get install -y -qq python3-numpy python3-matplotlib
```

Sanity checks on the master:
```bash
hdfs dfsadmin -report | head -30       # number of live DataNodes should equal WORKERS
yarn node -list                        # NodeManagers RUNNING
hdfs getconf -confKey dfs.replication  # 3
hdfs getconf -confKey dfs.blocksize    # 134217728 = 128 MB
ls /usr/lib/hadoop*/hadoop-streaming*.jar
```

---

## 8. Step 3 – Load data into HDFS

Generate the benchmark corpus **on the master** (it has a 100 GB disk). Sizes:

| Corpus | Purpose | Command size |
|---|---|---|
| Small (200 MB) | cluster smoke test | `--size-mb 200 --shards 4` |
| **Benchmark (3 GB)** | scaling and fault experiments | `--size-mb 3072 --shards 24` |

```bash
# small corpus first (smoke test, correctness check, baseline timing)
python3 gen_corpus.py --out ~/data/synth_200mb --size-mb 200 --shards 4 --vocab 50000
cat ~/data/synth_200mb/corpus_meta.txt
hdfs dfs -mkdir -p /tfidf/small && hdfs dfs -put ~/data/synth_200mb/part-* /tfidf/small/
bash run_pipeline.sh /tfidf/small /tfidf/out_small $(grep docs= ~/data/synth_200mb/corpus_meta.txt | cut -d= -f2) 4   # smoke test

# benchmark corpus
python3 gen_corpus.py --out ~/data/synth_3gb --size-mb 3072 --shards 24 --vocab 50000
cat ~/data/synth_3gb/corpus_meta.txt          # note docs=  (this is TOTAL_DOCS)

hdfs dfs -mkdir -p /tfidf/input
hdfs dfs -put ~/data/synth_3gb/part-* /tfidf/input/
hdfs dfs -ls -h /tfidf/input | head
```
Why 24 shards? Several files let the load be spread across DataNodes (the writing client's node always gets the first replica of each block, which matters for balance; see E1).

> **Important honesty point for the report:** the data is synthetic. Its word frequencies follow Zipf's law like real text, but it contains no grammar or meaning. It is used for *performance* measurements only. The real-text search demo (Section 14) uses Project Gutenberg books.

---

## 9. Experiments E1–E3: looking inside HDFS (question c)

### E1 – Where do blocks and replicas live?
```bash
hdfs fsck /tfidf/input -files -blocks -locations -racks | head -60
hdfs fsck /tfidf/input | tail -20          # summary: blocks, avg replication, under-replicated
hdfs dfsadmin -report                      # per-DataNode capacity and DFS used
```
**What to look for and record:**
- each file → several **blocks** (128 MB each); each block listed with **3 locations** (`DatanodeInfoWithStorage[ip:port,…]`);
- block size × number of blocks ≈ file size; the last block is smaller;
- `Average block replication: 3.0`, `Under replicated blocks: 0`, `Corrupt blocks: 0`;
- racks: Dataproc nodes appear under `/default-rack`. That is an honest limitation: **a single-zone Dataproc cluster has one rack, so you cannot observe rack-aware placement**. Explain the policy from theory (two racks, never three) and state that your cluster is flat.

Take a screenshot of the NameNode web UI → *Datanodes* tab and *Utilities → Browse the file system* → click a file → *Block information* (it lists the DataNodes holding each block).

### E2 – Block size controls the number of map tasks
```bash
hdfs dfs -mkdir -p /tfidf/input_32m
hdfs dfs -D dfs.blocksize=33554432 -put ~/data/synth_3gb/part-0000* /tfidf/input_32m/   # 32 MB blocks, first 10 shards
hdfs dfs -mkdir -p /tfidf/input_128m
hdfs dfs -put ~/data/synth_3gb/part-0000* /tfidf/input_128m/                             # default 128 MB
hdfs fsck /tfidf/input_32m  | grep -E "Total blocks|Total size"
hdfs fsck /tfidf/input_128m | grep -E "Total blocks|Total size"
```
Then run only Job 1 on each (`job1_variants.sh` prints `Launched map tasks`) and compare. Expectation: about 4× more map tasks with 32 MB blocks (one **input split per block** by default). Trade-off to discuss: more splits = more parallelism but more per-task start-up overhead and more NameNode metadata.

### E3 – Replication factor vs disk use and safety
```bash
hdfs dfs -du -s -h /tfidf/input_128m          # col 1: logical size, col 2: disk consumed with replication
hdfs dfs -setrep -w 2 /tfidf/input_128m       # -w waits until done
hdfs dfs -du -s -h /tfidf/input_128m
hdfs dfs -setrep -w 3 /tfidf/input_128m
```
Record the numbers: replication 3 costs **3×** the disk. The price of tolerating two simultaneous node losses.

---

## 10. Step 4 – Run the pipeline

```bash
TOTAL_DOCS=<the docs= value from corpus_meta.txt>
bash run_pipeline.sh /tfidf/input /tfidf/out_test $TOTAL_DOCS 8
```
Arguments: input dir, output base, N (documents), number of reducers.

Watch it in the YARN ResourceManager UI. You will see three applications, `tfidf-1-count`, `tfidf-2-doclen`, `tfidf-3-index`. For each, record from the console output (counters are printed at the end of each job):

| Counter | What it proves |
|---|---|
| `Launched map tasks`, `Data-local map tasks`, `Rack-local map tasks` | **Data locality**: the scheduler moved the computation to the block. High data-local share = "move code, not data" works |
| `Map input records` / `Map output records` | Job 1 emits one record per token, so output ≫ input |
| `Combine input records` / `Combine output records` | How much the combiner shrinks the data |
| `Reduce shuffle bytes` | Data actually moved across the network |
| `tfidf / documents` (custom) | Equals `TOTAL_DOCS`; if not, you lost documents |

**Correctness check on the cluster** (do this at least once on the small corpus):
```bash
hdfs dfs -cat /tfidf/out_test/job3/part-* | LC_ALL=C sort > mr_cluster.txt
python3 baseline_tfidf.py ~/data/synth_200mb base_cluster.txt
python3 validate.py mr_cluster.txt base_cluster.txt        # IDENTICAL
```
A pipeline that is fast but wrong is worthless. State this check in the report.

---

## 11. Experiment E4 – Scaling (question a)

**Goal:** same input, more workers → how much faster? Where does it stop being linear?

Procedure (cluster is created with 3 workers):
```bash
# 3 workers
bash bench_once.sh w3 /tfidf/input $TOTAL_DOCS 8

# grow to 4 workers (run from Cloud Shell, not the master)
gcloud dataproc clusters update $CLUSTER --region=$REGION --num-workers=4
# back on the master: new DataNodes are EMPTY. Re-load so blocks spread over all nodes:
hdfs dfs -rm -r -skipTrash /tfidf/input && hdfs dfs -mkdir /tfidf/input
hdfs dfs -put ~/data/synth_3gb/part-* /tfidf/input/
bash bench_once.sh w4 /tfidf/input $TOTAL_DOCS 8

# grow to 6 workers (same steps)
gcloud dataproc clusters update $CLUSTER --region=$REGION --num-workers=6
# re-load, then:
bash bench_once.sh w6 /tfidf/input $TOTAL_DOCS 8
```
Rules for a fair experiment:
- **Same input, same number of reducers (8)** in every run, otherwise you change two variables.
- Run each configuration **twice** and keep both rows (name them `w4`, `w4b`; the plot uses the first, you can average in the report). Cloud timings are noisy; one run is an anecdote.
- Optional but instructive: instead of re-loading, run `sudo -u hdfs hdfs balancer -threshold 5` on the master after resizing and discuss how long rebalancing takes. It is the real-world answer to "I added nodes, now what?".

Then:
```bash
python3 plot_results.py results.csv fig        # fig_runtime.png, fig_speedup.png
```
**How to interpret (write this in the report, in your own words):**
- Speed-up will almost certainly be **below linear**. Candidate reasons, each of which you can check in the UI: fixed per-job start-up cost (YARN containers, Python interpreter per task), the shuffle (network, not CPU), reducers running in a single wave, and the straggler reducer in Job 3 (skew, E7).
- Amdahl's law: if a fraction *s* of the work is serial, speed-up is capped at 1/*s*. Estimate *s* from your numbers.
- Do **not** claim a number you did not measure. Do not extrapolate to 1,000 nodes.

---

## 12. Experiment E5 – Kill a worker mid-job (questions b and c)

This is the best demo for the presentation: *the job finishes anyway, with the right answer.* Do it at **4 or more workers** (see Section 7).

1. Terminal A (master): check health and start a long run in the background.
```bash
hdfs fsck /tfidf/input | grep -E "Under replicated|Average block replication"
nohup bash run_pipeline.sh /tfidf/input /tfidf/out_fault $TOTAL_DOCS 8 > fault_run.log 2>&1 &
```
2. When Job 1 is about half through its map phase (YARN UI → application → progress bar), terminal B (**Cloud Shell**):
```bash
source env.sh
bash fault_inject.sh stop 1        # stops DataNode and NodeManager on worker 1
```
3. Terminal A, observe over the next minutes and **record timestamps**:
```bash
hdfs dfsadmin -report | grep -E "Live datanodes|Dead datanodes"     # Dead: 1 after ~90 s
yarn node -list -all                                                 # worker 1 → LOST after ~60 s
hdfs fsck / | grep -E "Under replicated|Missing|Corrupt|Average block replication"
tail -f fault_run.log                                                # job continues; failed attempts are retried
```
4. Expected sequence (explain each step in the report):
   - tasks on the dead node **fail and are re-executed on other nodes** (look for `Failed map tasks`/killed attempts in counters or the JobHistory UI);
   - the NameNode notices missed heartbeats, marks the DataNode dead, finds blocks with only 2 replicas (**under-replicated**) and **copies them to other DataNodes** until `Under replicated blocks: 0`;
   - the job completes; compare its output with a clean run with `validate.py` → **IDENTICAL**.
5. Bring the node back and watch the opposite effect:
```bash
bash fault_inject.sh start 1       # Cloud Shell
hdfs fsck / | grep -i "over replicated"   # extra replicas get trimmed
```
**Honest caveats:** (i) the dead-node timers were shortened by the cluster properties; with defaults the same recovery takes ~10 minutes. (ii) You killed *workers*, not the NameNode or the master. The NameNode is a single point of failure in this setup (only HA clusters have two). Say so; it is the same design trade-off GFS made with its single master.
If `systemctl` unit names differ on your image, run `systemctl list-units | grep -E "hdfs|yarn"` on the worker.

---

## 13. Experiments E6–E7: combiner, skew, baseline (question b / a)

### E6 – What does the combiner buy you?
```bash
bash job1_variants.sh /tfidf/input_128m 8
```
Compare the two blocks of output. Expected: `Combine input records` ≫ `Combine output records`, and `Reduce shuffle bytes` clearly smaller **with** the combiner, while the final result is the same. Put both numbers in a table. This is the single clearest illustration of "the shuffle is the expensive part".

### E7 – Skew and the straggler
Open the JobHistory UI → job `tfidf-3-index` → *Reduce* tasks → sort by elapsed time. One or two reducers will take much longer: they got the extremely common words. Screenshot it. Discussion: job time = slowest reducer; fixes are more reducers, a combiner-like pre-aggregation, key salting, or dropping stop-words (we drop a small list already in Job 1).

### E8 – The single-machine baseline (question a)
On the master (8 GB RAM):
```bash
sudo apt-get install -y -qq time        # provides /usr/bin/time -v
/usr/bin/time -v python3 baseline_tfidf.py ~/data/synth_200mb base_200.txt 2> time_200.txt
/usr/bin/time -v python3 baseline_tfidf.py ~/data/synth_3gb  base_3gb.txt  2> time_3gb.txt   # may be killed
grep -E "Elapsed|Maximum resident" time_*.txt
```
Record time and peak memory for 200 MB, 1 GB, 3 GB. Plot memory vs input size. If the 3 GB run is killed (`Killed` / MemoryError), **that is your result**: one process, one memory, one disk. Do not "fix" it by buying a bigger VM during the experiment; instead discuss that a bigger VM only moves the wall (vertical scaling) at superlinear cost. Add the baseline to `results.csv` by hand as a row with label `baseline` and `workers=1` if it finished.

---

## 14. Search demo, results, clean-up, troubleshooting

### Search demo on real text
```bash
python3 fetch_gutenberg.py --out ~/data/gutenberg --count 300       # ~100-200 MB of books; takes minutes (polite delay)
cat ~/data/gutenberg/corpus_meta.txt
hdfs dfs -mkdir -p /tfidf/books && hdfs dfs -put ~/data/gutenberg/part-00000.txt /tfidf/books/
bash run_pipeline.sh /tfidf/books /tfidf/out_books $(grep docs= ~/data/gutenberg/corpus_meta.txt | cut -d= -f2) 4
hdfs dfs -cat /tfidf/out_books/job3/part-* > books_index.txt
python3 query.py books_index.txt whale harpoon captain --top 5
```
Sensible output: documents such as *Moby-Dick* (`pg2701`) should rank for "whale". If the ranking looks right, you have a convincing 30-second demo. (Book IDs are Project Gutenberg catalogue numbers.)

### What to save before deleting the cluster
```bash
# on the master
tar czf results_bundle.tgz results.csv run_*.log exp_*.log fault_run.log time_*.txt
gcloud storage cp results_bundle.tgz $BUCKET/
# from Cloud Shell: also download to your laptop through the Cloud Shell menu (⋮ → Download)
```
Screenshots to collect (a checklist for the report/slides): NameNode *Datanodes* tab; a file's *Block information*; YARN ResourceManager during Job 1; JobHistory reducer-time list; `fsck` output before/after the node kill; the two plots.

### Clean-up
```bash
bash delete_cluster.sh        # from Cloud Shell; verifies nothing is left
gcloud storage rm -r $BUCKET  # only after you saved the bundle
```

### Troubleshooting (most likely problems first)
| Symptom | Likely cause / fix |
|---|---|
| `create_cluster.sh`: unknown flag `--delete-max-idle` | Older gcloud: use `--max-idle` / `--max-age`. Check with `gcloud dataproc clusters create --help` |
| Quota error (`CPUS`, `IN_USE_ADDRESSES`) | Request less: `WORKERS=3`, scale only to 4; or pick another region |
| `hadoop-streaming jar not found` | `find / -name "hadoop-streaming*.jar" 2>/dev/null` and hardcode `JAR` in `run_pipeline.sh` |
| `python3: not found` inside tasks | Check `which python3` on a worker; install if missing |
| Job fails with `Container killed ... memory` | `e2-standard-2` is small; lower reducers/mappers per node or use `e2-standard-4` (costs more) |
| `Streaming Command Failed` with no clue | Test the same stage locally with `head -n 1000 file | python3 job1_map.py | sort | python3 job1_reduce.py`; also read the task logs in the JobHistory UI |
| `Output directory already exists` | `run_pipeline.sh` deletes `$BASE`; for ad-hoc runs `hdfs dfs -rm -r -skipTrash <dir>` |
| Counter `tfidf/documents` ≠ TOTAL_DOCS | A reducer died mid-way or a doc id contains a TAB; check `gen_corpus` output and logs |
| Keys sorted differently locally vs on cluster | Always `export LC_ALL=C` locally |
| Fault experiment: `Dead datanodes: 1` never appears | Check the property: `hdfs getconf -confKey dfs.namenode.heartbeat.recheck-interval` (should be 30000) |
| `systemctl: unit not found` | See Section 12; list units on the worker |
| Re-replication does not happen | You have only as many workers as replicas (3 workers, factor 3). Resize to 4+ |

---

## 15. Team split and timeline (today is 9 Nov, deadline 20 Nov)

Three people, each owns one question *and* one part of the lab, so everyone can answer questions about "their" evidence in the presentation.

| Person | Question | Lab ownership | Report sections |
|---|---|---|---|
| **A** | (a) single machine + (d) history | Scaling E4 + baseline E8, plots | 2, 3 |
| **B** | (b) map / shuffle / reduce | Pipeline code, E6 combiner, E7 skew | 4 |
| **C** | (c) HDFS | E1–E3, E5 fault injection, fsck screenshots | 5 |

| Date | Milestone |
|---|---|
| 9–10 Nov | Everyone: Section 6 locally. Agree the split. Check GCP quota and set a budget alert |
| 11 Nov | Create the cluster (Section 7), load the 200 MB smoke corpus, run pipeline, validate |
| 12–13 Nov | Generate 3 GB, run E1–E3, E6, E7 |
| 14 Nov | E4 scaling (3/4/6 workers, two runs each) |
| 15 Nov | E5 fault injection (record the screen!), E8 baseline |
| 16 Nov | Search demo, collect all results/screenshots, **delete the cluster** |
| 17–18 Nov | Fill measured numbers into the report and slides; rehearse with a timer |
| 19 Nov | Buffer (reruns, formatting, proof-reading) |
| 20 Nov | Submit |

A cluster is cheap, but **time is not**: if E4 fails on the first attempt you still have two buffer days. Don't leave the cloud work to 18 Nov.

---

## 16. Extensions (only if everything above is done)

1. **In-mapper combining:** count tokens inside `job1_map.py` with a dict per line and compare shuffle bytes with the combiner version. Which wins and why?
2. **Order inversion in Job 2:** emit a special key that carries the document length so the reducer needs no buffering.
3. **Speculative execution:** add `-D mapreduce.map.speculative=true`/`false`, create a slow node (`stress` on one worker) and compare.
4. **Same pipeline in Spark** on the same cluster (`pyspark`), measure the speed difference and connect it to "why Spark replaced MapReduce for multi-stage work".
5. **Small-files problem:** put 100,000 tiny files in HDFS and watch NameNode memory and job start-up time.
6. **Compress map output** (`-D mapreduce.map.output.compress=true`) and compare `Reduce shuffle bytes` and time.

---

## Appendix – Quick reference of the commands you will use most
```bash
hdfs dfs -ls -h /path                      # list
hdfs dfs -put local hdfs_dir               # upload
hdfs dfs -du -s -h /path                   # size (logical, with replication)
hdfs dfs -setrep -w N /path                # change replication
hdfs fsck /path -files -blocks -locations  # block map
hdfs dfsadmin -report                      # DataNodes
yarn node -list -all                       # NodeManagers
yarn application -list                     # running jobs
mapred job -list                           # (alternative job list)
gcloud dataproc clusters list --region=$REGION
```
