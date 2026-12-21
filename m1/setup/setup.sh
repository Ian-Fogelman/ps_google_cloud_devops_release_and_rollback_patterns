#!/usr/bin/env bash
# Step 1, once per project: enable APIs, create the image repository,
# and build the checkout v1 and v2 images. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")"
source ./env.sh

echo "Enabling APIs..."
gcloud services enable compute.googleapis.com run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com

if gcloud artifacts repositories describe "$REPO" --location="$REGION" >/dev/null 2>&1; then
  echo "Repository $REPO already exists."
else
  echo "Creating repository $REPO..."
  gcloud artifacts repositories create "$REPO" --repository-format=docker --location="$REGION"
fi

# Cloud Build runs as the default compute service account in newer projects.
# Skip this if your project already grants it Editor.
SA="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')-compute@developer.gserviceaccount.com"
for ROLE in roles/artifactregistry.writer roles/logging.logWriter roles/storage.objectViewer; do
  gcloud projects add-iam-policy-binding "$PROJECT_ID" --member="serviceAccount:$SA" \
    --role="$ROLE" --condition=None --quiet >/dev/null
done

for V in v1 v2; do
  echo "Building checkout:$V..."
  gcloud builds submit --config=cloudbuild.yaml --substitutions="_IMAGE=$IMAGE:$V,_VERSION=$V" .
done

echo "Done. Images: $IMAGE:v1 and $IMAGE:v2. Next: bash reset.sh"
