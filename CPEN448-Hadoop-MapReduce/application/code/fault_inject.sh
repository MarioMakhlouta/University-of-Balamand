#!/usr/bin/env bash
# FAULT-TOLERANCE EXPERIMENT helper. Run from Cloud Shell (needs gcloud), NOT on the master.
#   source env.sh
#   bash fault_inject.sh stop   <worker-index>   # kill HDFS DataNode + YARN NodeManager on worker N
#   bash fault_inject.sh start  <worker-index>   # bring them back
#   bash fault_inject.sh status <worker-index>
#
# Worker VMs are named  <cluster>-w-0, <cluster>-w-1, ...
# The systemd unit names below are the Dataproc defaults; if they do not exist on your
# image run `systemctl list-units | grep -E "hdfs|yarn"` on the worker and adjust.
set -euo pipefail
: "${CLUSTER:?run: source env.sh}"
ACTION="$1"; IDX="${2:-0}"
VM="${CLUSTER}-w-${IDX}"
run() { gcloud compute ssh "$VM" --zone="$ZONE" --command="$1"; }

case "$ACTION" in
  stop)   run "sudo systemctl stop hadoop-hdfs-datanode hadoop-yarn-nodemanager; echo stopped on \$(hostname)" ;;
  start)  run "sudo systemctl start hadoop-hdfs-datanode hadoop-yarn-nodemanager; echo started on \$(hostname)" ;;
  status) run "systemctl is-active hadoop-hdfs-datanode hadoop-yarn-nodemanager" ;;
  *) echo "usage: $0 stop|start|status <worker-index>"; exit 1 ;;
esac
