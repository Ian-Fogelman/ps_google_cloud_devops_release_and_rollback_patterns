#!/usr/bin/env bash
# Step 1, once per project: enable APIs, create the image repository,
# and build the checkout v1 and v2 images. Safe to run again.
#
# Requirements (see "Requirements" in m1/m1_demo_tasks.md):
#   - A project selected in gcloud:   gcloud config get-value project
#   - Billing linked to that project: gcloud billing projects describe PROJECT_ID
#     (create a billing account in the console if "gcloud billing accounts list" is empty,
#      then: gcloud billing projects link PROJECT_ID --billing-account=ACCOUNT_ID)
#   - Owner role on the project, and public Cloud Run services allowed
set -euo pipefail
cd "$(dirname "$0")"
source ./env.sh

echo "Checking billing..."
if BILLING=$(gcloud billing projects describe "$PROJECT_ID" --format='value(billingEnabled)' 2>/dev/null); then
  if [ "$BILLING" != "True" ]; then
    cat >&2 <<EOF

Billing is not enabled for project $PROJECT_ID, so the APIs can't be enabled.

  1. Find an open billing account:   gcloud billing accounts list
     (If it lists 0 items, create one in the console: Billing > Create account.)
  2. Link it to the project:         gcloud billing projects link $PROJECT_ID --billing-account=ACCOUNT_ID
  3. Check it worked (expect True):  gcloud billing projects describe $PROJECT_ID --format='value(billingEnabled)'

Then run: bash setup.sh
EOF
    exit 1
  fi
  echo "Billing is enabled."
else
  echo "Couldn't check billing (no permission to read it). Continuing; if the next step fails with a billing error, link billing first." >&2
fi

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

# On a new project, Cloud Build and the role grants above can take a few
# minutes to take effect, and builds fail with PERMISSION_DENIED until they do.
# Retry each build up to 4 times, 60 seconds apart.
for V in v1 v2; do
  for ATTEMPT in 1 2 3 4; do
    echo "Building checkout:$V (attempt $ATTEMPT of 4)..."
    if gcloud builds submit --config=cloudbuild.yaml --substitutions="_IMAGE=$IMAGE:$V,_VERSION=$V" .; then
      break
    fi
    if [ "$ATTEMPT" = 4 ]; then
      echo "The build failed 4 times. See \"If Something Fails\" in m1/m1_demo_tasks.md." >&2
      exit 1
    fi
    echo "Build failed. Cloud Build may still be setting up on a new project. Retrying in 60 seconds..." >&2
    sleep 60
  done
done

echo "Done. Images: $IMAGE:v1 and $IMAGE:v2. Next: bash reset.sh"
