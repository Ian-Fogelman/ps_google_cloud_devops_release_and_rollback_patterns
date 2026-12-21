# Module 1 demo variables. Edit PROJECT_ID, then the scripts in this folder load this file.
export PROJECT_ID=your-project-id
export REGION=us-central1
export REPO=m1-demo
export SERVICE=checkout
export IMAGE=$REGION-docker.pkg.dev/$PROJECT_ID/$REPO/checkout

if [ "$PROJECT_ID" = "your-project-id" ]; then
  echo "Edit PROJECT_ID in m1/setup/env.sh first." >&2
  return 1 2>/dev/null || exit 1
fi

gcloud config set project "$PROJECT_ID" --quiet >/dev/null
