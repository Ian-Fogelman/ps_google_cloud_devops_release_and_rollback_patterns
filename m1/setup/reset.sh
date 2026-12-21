#!/usr/bin/env bash
# Step 2, before every take: delete the checkout service if it exists, then
# deploy v1 fresh, so the recording starts with one revision taking 100% of traffic.
set -euo pipefail
cd "$(dirname "$0")"
source ./env.sh

if gcloud run services describe "$SERVICE" --region="$REGION" >/dev/null 2>&1; then
  echo "Deleting the existing $SERVICE service..."
  gcloud run services delete "$SERVICE" --region="$REGION" --quiet
fi

echo "Deploying $SERVICE with v1..."
gcloud run deploy "$SERVICE" --image="$IMAGE:v1" --region="$REGION" --allow-unauthenticated --quiet

gcloud run revisions list --service="$SERVICE" --region="$REGION"
echo "Ready. Next: bash load.sh in a separate Cloud Shell tab, kept off screen."
