#!/usr/bin/env bash
# Edit these values ONCE, then `source env.sh` in every new terminal / Cloud Shell session.
export PROJECT_ID="YOUR_GCP_PROJECT_ID"        # gcloud projects list
export REGION="us-central1"                    # pick one region and stay in it
export ZONE="${REGION}-b"
export CLUSTER="tfidf-lab"
export BUCKET="gs://${PROJECT_ID}-tfidf-lab"   # staging/backup bucket (created by create_cluster.sh)

# Cluster shape used by create_cluster.sh. e2-standard-2 = 2 vCPU / 8 GB, the cheapest
# size that is still comfortable for Hadoop. Check your vCPU quota before going bigger.
export MASTER_TYPE="e2-standard-2"
export WORKER_TYPE="e2-standard-2"
export WORKERS=3                               # >=3 is REQUIRED for the replication-factor-3 / DataNode-failure experiment
