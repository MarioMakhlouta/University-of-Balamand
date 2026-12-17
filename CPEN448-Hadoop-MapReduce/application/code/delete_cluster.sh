#!/usr/bin/env bash
# ALWAYS run this when you stop working. Billing continues while the cluster exists.
#   source env.sh && bash delete_cluster.sh
set -euo pipefail
: "${CLUSTER:?run: source env.sh}"
gcloud dataproc clusters delete "$CLUSTER" --region="$REGION" --quiet
echo "Deleted. Verify nothing is left running:  gcloud dataproc clusters list --region=$REGION"
gcloud compute instances list
