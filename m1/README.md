# Module 1: Release patterns and targets

Everything for Module 1 is in this folder. The clip 5 demo is self-contained: it doesn't depend on the Module 2 or Module 3 setup.

## Files

| File | What it is |
|---|---|
| `m1_script.md` | Slide narration for clips 1-5 |
| `m1_demo_tasks.md` | Run sheet for the clip 5 console demo: every step and every line of narration |
| `decision_worksheet.md` | Blank decision worksheet for learners |
| `setup/` | Scripts and app files the clip 5 demo needs |

## Prepare the clip 5 demo

Run these in Cloud Shell, from `m1/setup`. Nothing here is recorded.

**Before you start:** the project needs a linked billing account, or `setup.sh` fails at its first step. Check with:

```bash
gcloud billing projects describe $(gcloud config get-value project) --format='value(billingEnabled)'   # expect True
```

The full list of requirements and fixes is in [`m1_demo_tasks.md`](m1_demo_tasks.md#requirements).

1. **Set your project.** The scripts use your current `gcloud` project. Check it with `gcloud config get-value project`, or change it with `gcloud config set project YOUR_PROJECT_ID`.
2. **One-time setup:** enable the APIs, create the `m1-demo` image repository, and build `checkout:v1` and `checkout:v2`. This takes a few minutes.

   ```bash
   bash setup.sh
   ```

3. **Before every take:** delete the `checkout` service and deploy v1 fresh, so v1 is the only revision and takes 100% of traffic.

   ```bash
   bash reset.sh
   ```

4. **Start the load:** in a second Cloud Shell tab that stays off screen, start sending requests. Start it at least 10 minutes before recording, so **Observability > Metrics** has data.

   ```bash
   bash load.sh
   ```

5. **Record:** follow [`m1_demo_tasks.md`](m1_demo_tasks.md).
6. **Clean up:** stop the load with Ctrl+C, then delete the service. Add `--all` to delete the image repository too.

   ```bash
   bash cleanup.sh
   ```

To record another take, run `reset.sh` again and restart `load.sh`.

## What gets created

| Resource | Name |
|---|---|
| Artifact Registry repository | `m1-demo` in `us-central1` |
| Images | `m1-demo/checkout:v1`, `m1-demo/checkout:v2` |
| Cloud Run service | `checkout` in `us-central1`, public access |

The demo uses its own repository, so it doesn't collide with the `demo/checkout` images that the Module 2 and Module 3 demos build.

> **Note:** If your organization blocks public access to Cloud Run services, `reset.sh` deploys the service but fails to make it public. Use a project without that policy, or open the tagged URL with an identity token instead.
