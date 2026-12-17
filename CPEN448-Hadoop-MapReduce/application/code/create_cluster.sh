#!/usr/bin/env bash
# Create the Dataproc cluster (Hadoop on Google Cloud). Run from Cloud Shell or a terminal with gcloud.
#   source env.sh && bash create_cluster.sh
#
# Cost safety nets (read them - they are the most important flags here):
#   --delete-max-idle=60m   cluster deletes ITSELF after 60 min with no jobs
#   --delete-max-age=8h     cluster deletes ITSELF 8 h after creation, whatever happens
#   (Older gcloud versions call these --max-idle / --max-age. If gcloud rejects a flag,
#    run `gcloud dataproc clusters create --help | grep -i -E "max-idle|max-age"`.)
#
# HDFS properties set here (prefix "hdfs:" = hdfs-site.xml):
#   dfs.replication=3                           explicit replication factor 3 (Dataproc's default can be lower)
#   dfs.namenode.heartbeat.recheck-interval     milliseconds. A DataNode is declared dead after
#       2 x recheck-interval + 10 x heartbeat(3 s). Default 300000 ms => 10.5 min.
#       30000 ms => 90 s, so the fault-tolerance experiment fits in a demo/video.
#   yarn:yarn.nm.liveness-monitor.expiry-interval-ms=60000   (yarn-site.xml)
#       YARN declares a silent NodeManager LOST after this long. Default 600000 (10 min);
#       60 s lets the job recover quickly enough to film.
set -euo pipefail
: "${PROJECT_ID:?run: source env.sh}"

gcloud config set project "$PROJECT_ID"
gcloud services enable dataproc.googleapis.com compute.googleapis.com storage.googleapis.com

# Bucket for backups of results (HDFS dies with the cluster!)
gcloud storage buckets create "$BUCKET" --location="$REGION" 2>/dev/null || echo "bucket exists"

gcloud dataproc clusters create "$CLUSTER" \
  --region="$REGION" --zone="$ZONE" \
  --image-version=2.2-debian12 \
  --master-machine-type="$MASTER_TYPE" --master-boot-disk-size=100GB \
  --worker-machine-type="$WORKER_TYPE" --worker-boot-disk-size=100GB \
  --num-workers="$WORKERS" \
  --delete-max-idle=60m --delete-max-age=8h \
  --properties="hdfs:dfs.replication=3,hdfs:dfs.namenode.heartbeat.recheck-interval=30000,yarn:yarn.nm.liveness-monitor.expiry-interval-ms=60000" \
  --enable-component-gateway

echo "Cluster ready. SSH:  gcloud compute ssh ${CLUSTER}-m --zone=$ZONE"
