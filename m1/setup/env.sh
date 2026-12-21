# Module 1 demo variables. The scripts in this folder load this file.
# PROJECT_ID defaults to your current gcloud project. To use another one:
#   export PROJECT_ID=other-project   (before running a script)
export PROJECT_ID=${PROJECT_ID:-$(gcloud config get-value project 2>/dev/null)}
export REGION=us-central1
export REPO=m1-demo
export SERVICE=checkout
export IMAGE=$REGION-docker.pkg.dev/$PROJECT_ID/$REPO/checkout

if [ -z "$PROJECT_ID" ] || [ "$PROJECT_ID" = "(unset)" ]; then
  echo "No project set. Run: gcloud config set project YOUR_PROJECT_ID" >&2
  return 1 2>/dev/null || exit 1
fi

echo "Using project $PROJECT_ID"
gcloud config set project "$PROJECT_ID" --quiet >/dev/null 2>&1
