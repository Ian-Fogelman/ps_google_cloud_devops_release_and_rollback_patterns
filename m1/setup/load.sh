#!/usr/bin/env bash
# Step 3: send steady requests so Observability > Metrics has data. Start it at least
# 10 minutes before recording, keep it off screen, and press Ctrl+C to stop.
set -uo pipefail
cd "$(dirname "$0")"
source ./env.sh

URL=$(gcloud run services describe "$SERVICE" --region="$REGION" --format='value(status.url)')
echo "Sending requests to $URL. Press Ctrl+C to stop."
while true; do
  curl -s -o /dev/null "$URL"
  sleep 0.5
done
