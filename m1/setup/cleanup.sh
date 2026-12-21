#!/usr/bin/env bash
# Step 5, after recording: delete the checkout service.
# Pass --all to also delete the m1-demo image repository.
set -euo pipefail
cd "$(dirname "$0")"
source ./env.sh

gcloud run services delete "$SERVICE" --region="$REGION" --quiet || true

if [ "${1:-}" = "--all" ]; then
  gcloud artifacts repositories delete "$REPO" --location="$REGION" --quiet
fi
echo "Cleaned up."
