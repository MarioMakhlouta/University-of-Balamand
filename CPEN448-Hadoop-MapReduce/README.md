# Hadoop MapReduce on Google Cloud Dataproc (CPEN448)

**University of Balamand · BE Computer Engineering · Fall 2026**  
**Course:** CPEN448 — Cloud Computing and Big Data  
**Deadline:** November 20, 2026

## What it does

Implements and benchmarks distributed data processing using Apache Hadoop (MapReduce) deployed on Google Cloud Dataproc. Analyzes speedup, efficiency, and fault tolerance across multi-node HDFS/YARN clusters.

## Tech Stack

- **Cloud:** Google Cloud Platform (Dataproc managed Hadoop)
- **Processing:** Hadoop MapReduce (Java / Python streaming)
- **Storage:** HDFS (distributed file system)
- **Cluster manager:** YARN
- **Analysis:** Speedup curves, efficiency plots, Amdahl's law validation

## Lab Coverage

| Lab | Topic |
|-----|-------|
| Lab 1 | IaaS — Google Compute Engine (VM creation, startup scripts, instance templates) |
| Lab 2 | IaaS — Managed Instance Groups, autoscaling, load balancing |
| Lab 3 | PaaS — Google App Engine (versioning, traffic splitting, cron jobs) |
| Lab 4 | CaaS — Cloud Run (containerized services, serverless scaling) |
| Lab 5+ | Hadoop, HDFS, MapReduce, YARN, Dataproc |

## Project

- Deployed Hadoop cluster on GCP Dataproc
- Implemented MapReduce jobs (word count + custom analytics)
- Benchmarked speedup across 1, 2, 4 node configurations
- Fault injection: killed a TaskTracker mid-job and verified YARN recovery
- Presented results in 22-minute live demo (3 speakers)

## Key results

- Speedup scales sub-linearly (Amdahl overhead from map/reduce coordination)
- YARN correctly rescheduled failed tasks without job failure
- HDFS replication factor = 3 maintained data availability under node failure
