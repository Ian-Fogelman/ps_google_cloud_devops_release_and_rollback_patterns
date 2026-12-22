# Module 1: Release patterns and targets

Everything for Module 1 is in this folder. The clip 5 demo is self-contained: it doesn't depend on the Module 2 or Module 3 setup.

## Files

| File | What it is |
|---|---|
| `m1_demo.md` | Step-by-step guide for the clip 5 demo: run a canary release on Cloud Run, then roll back |
| `decision_worksheet.md` | Blank decision worksheet for scoring your own services |
| `setup/` | Scripts and app files the clip 5 demo needs |

## Prepare the clip 5 demo

Run these in Cloud Shell in the Google Cloud console, from `m1/setup`. Google Chrome works best.

**Before you start:** the project needs a linked billing account, or `setup.sh` fails at its first step. Check with:

```bash
gcloud billing projects describe $(gcloud config get-value project) --format='value(billingEnabled)'   # expect True
```

The full list of requirements and fixes is in [`m1_demo.md`](m1_demo.md#requirements).

1. **Set your project.** The scripts use your current `gcloud` project. Check it with `gcloud config get-value project`, or change it with `gcloud config set project YOUR_PROJECT_ID`.
2. **One-time setup:** enable the APIs, create the `m1-demo` image repository, and build `checkout:v1` and `checkout:v2`. This takes a few minutes.

   ```bash
   bash setup.sh
   ```

3. **Deploy v1:** create the `checkout` service from the v1 image, so v1 is the only revision and takes 100% of traffic.

   ```bash
   source env.sh
   gcloud run deploy checkout --image=$IMAGE:v1 --region=$REGION --allow-unauthenticated --quiet
   ```

4. **Start the load (optional):** in a second Cloud Shell tab, start sending requests. Give it about 10 minutes, so **Observability > Metrics** has data.

   ```bash
   bash load.sh
   ```

5. **Run the demo:** follow [`m1_demo.md`](m1_demo.md).
6. **Clean up:** stop the load with Ctrl+C, then delete the service. If you're done with the module, add `--all` to delete the image repository too. See [Clean Up](m1_demo.md#clean-up).

   ```bash
   bash cleanup.sh
   ```

To run the demo again, run `bash reset.sh` and restart `load.sh`. See [Run the Demo Again](m1_demo.md#run-the-demo-again).

## What gets created

| Resource | Name |
|---|---|
| Artifact Registry repository | `m1-demo` in `us-central1` |
| Images | `m1-demo/checkout:v1`, `m1-demo/checkout:v2` |
| Cloud Run service | `checkout` in `us-central1`, public access |

The demo uses its own repository, so it doesn't collide with the `demo/checkout` images that the Module 2 and Module 3 demos build.

> **Note:** If your organization blocks public access to Cloud Run services, the v1 deploy creates the service but fails to make it public. Use a project without that policy, or open the tagged URL with an identity token instead.
