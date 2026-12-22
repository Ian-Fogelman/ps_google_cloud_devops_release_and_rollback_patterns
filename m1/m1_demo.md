# Demo: Run a Canary Release on Cloud Run

> **Note:** Globomantics is a fictional company. Fictional names only; no affiliation with or endorsement by any real company.

In this demo, you run a canary release for the Globomantics Checkout API in the Cloud Run console. You mark the rollback point, deploy a new revision with no traffic, tag and test it, and ramp traffic from 10% to 50% to 100%. Then you roll back to the prior revision.

- **Time:** about 30 minutes, including setup
- **Cost:** a few cents. Cloud Run scales to zero and the images are small. Clean up when you finish.
- **What you build:** one Cloud Run service, `checkout`, and two images, `m1-demo/checkout:v1` and `m1-demo/checkout:v2`, in Artifact Registry. The scripts in [`setup/`](setup/) create all of it.
- **Self-contained:** this demo doesn't depend on the Module 2 or Module 3 setup. It uses its own `m1-demo` repository, so it doesn't collide with the `demo/checkout` images those demos build.

## Before You Start

Every command in this demo runs in **Cloud Shell** in the Google Cloud console. To open it, click **Activate Cloud Shell** (the **>_** icon at the top right of the console). Cloud Shell runs bash with `gcloud` already installed and signed in, so you don't need to install anything on your own computer.

> **Tip:** Use **Google Chrome** for the console and Cloud Shell. They work best in Chrome, and these steps were checked against the console in Chrome.

### Requirements

Check all of these before you run anything. `setup.sh` stops at its first command if billing isn't linked.

| Requirement | How to check | If it's missing |
|---|---|---|
| A Google Cloud project, selected in Cloud Shell | `gcloud config get-value project` prints your project ID | `gcloud config set project YOUR_PROJECT_ID` |
| An open billing account you can use | `gcloud billing accounts list` shows an account with `OPEN: True` | Create one at **Billing > Create account** in the console. The command line can't create one. If someone else owns the account, ask them to grant you **Billing Account User** on it. |
| Billing linked to the project | `gcloud billing projects describe $(gcloud config get-value project) --format='value(billingEnabled)'` prints `True` | `gcloud billing projects link $(gcloud config get-value project) --billing-account=ACCOUNT_ID`, using the `ACCOUNT_ID` from the list |
| Owner role on the project | You created the project, or **IAM & Admin > IAM** lists you as Owner | Ask the project owner. Without Owner, you need rights to enable APIs, create Artifact Registry repositories, grant IAM roles and deploy to Cloud Run. |
| Public Cloud Run services allowed | No organization policy blocks `allUsers`. Personal Gmail projects have no organization, so they're fine. | Use a project outside the organization, or one without that policy. |

> **Note:** Your project must be linked to a billing account before the setup script can enable Cloud Run, Artifact Registry and Cloud Build. A [Google Cloud free trial](https://cloud.google.com/free) account works: the demo costs a few cents, which come out of the trial credit. To check which billing account your project uses, run:
>
> ```bash
> gcloud billing projects describe $(gcloud config get-value project)
> ```
>
> `billingEnabled: true` means the project is linked, and `billingAccountName` shows the account. You can also see this in the console, on the **Billing** card of the project dashboard.

## Set Up (about 15 min)

These steps start from a fresh project and a fresh Cloud Shell. To run the demo a second time, see [Run the Demo Again](#run-the-demo-again) at the end.

1. **Get the files into Cloud Shell.** Clone the course repo from your home folder, then go to the Module 1 setup folder:

   ```bash
   cd ~
   git clone https://github.com/Ian-Fogelman/ps_google_cloud_devops_release_and_rollback_patterns.git
   cd ps_google_cloud_devops_release_and_rollback_patterns/m1/setup
   ls
   ```

   You should see `cleanup.sh  cloudbuild.yaml  Dockerfile  env.sh  load.sh  main.py  reset.sh  setup.sh`.

2. **Check your project.** The scripts use your current `gcloud` project, so there's nothing to edit:

   ```bash
   gcloud config get-value project
   ```

   If it's blank or wrong, run `gcloud config set project YOUR_PROJECT_ID`. Each script prints `Using project ...` when it starts.

3. **Run the setup script.** It enables the APIs, creates the `m1-demo` repository, grants Cloud Build the roles it needs, and builds `checkout:v1` and `checkout:v2`. If Cloud Shell asks you to authorize, click **Authorize**.

   ```bash
   bash setup.sh
   ```

   It takes about 5 minutes. Two builds run, and each ends with `STATUS: SUCCESS`. The last line is:

   ```text
   Done. Images: us-central1-docker.pkg.dev/<project>/m1-demo/checkout:v1 and ...:v2. Next: deploy v1.
   ```

4. **Check the images.** You should see two rows for `checkout`, one tagged `v1` and one tagged `v2`:

   ```bash
   source env.sh
   gcloud artifacts docker images list $REGION-docker.pkg.dev/$PROJECT_ID/$REPO --include-tags
   ```

5. **Deploy v1.** This creates the `checkout` service, running the v1 image, open to the public:

   ```bash
   gcloud run deploy checkout --image=$IMAGE:v1 --region=$REGION --allow-unauthenticated --quiet
   ```

   It takes about a minute, and ends with the service URL. If you opened a new Cloud Shell tab since step 4, run `source env.sh` first.

6. **Check v1 responds:**

   ```bash
   curl -s $(gcloud run services describe checkout --region=us-central1 --format='value(status.url)'); echo
   ```

   You should see `Globomantics Checkout API v1`. The app doesn't end its reply with a new line, so the `echo` puts your prompt back on its own line. Without it, the reply runs straight into the prompt and is easy to miss.

7. **Start the load (optional).** To see data in **Observability > Metrics**, open a second Cloud Shell tab (**+**). A new tab starts in your home folder, so go to the setup folder first:

   ```bash
   cd ~/ps_google_cloud_devops_release_and_rollback_patterns/m1/setup
   bash load.sh
   ```

   Leave it running for about 10 minutes before you look at the metrics. It prints one line and then stays quiet. To check that the requests are arriving, open the service's [Observability > Logs](https://console.cloud.google.com/run/detail/us-central1/checkout/observability/logs) page. It opens for the project selected in the console.

8. **Open the service.** In the console, open **Cloud Run > Services > checkout > Revision History**. There should be one revision, such as `checkout-00001-abc`, taking 100% of the traffic.

## Steps

### 1. Introduce the Canary Release

Globomantics runs its Checkout API on Cloud Run. Right now, one revision, running version 1, serves all of the traffic, and version 2 is ready to ship.

In a canary release, the new version gets a small slice of real traffic first. If the canary stays healthy, you shift more traffic to it in steps, until it takes all of it. If it doesn't, you move the traffic back to the old version. Checkout takes payments and is latency-sensitive, so a small first slice limits how many customers a bad release can reach, and rollback stays fast.

Here's the plan:

1. Mark the rollback point.
2. Deploy version 2 with no traffic, and test it on its own URL.
3. Send it 10%, then 50%, then 100% of the traffic.
4. Roll back, to show how quickly you can recover.

### 2. Mark the Rollback Point

1. On the **Revision History** tab, select the v1 revision (for example, `checkout-00001-abc`). Its details open to the right of the list.
2. Find **Image**. It shows `m1-demo/checkout@sha256:…`: the v1 image, pinned by its digest rather than its tag.

This revision is your rollback point. Cloud Run keeps it after you deploy, so you can always move traffic back to it. Note its name.

> **Note:** The **Traffic** column shows **100% (to latest)**, which means traffic follows whichever revision is newest. Because you clear **Serve this revision immediately** in the next step, Cloud Run pins the traffic to this revision instead, so v2 starts at 0%.

### 3. Deploy Version 2 with No Traffic

1. Click the service's **Containers** tab, in the tab row under the service name.
2. Under **Container settings**, next to **Container image URL** (it shows `…/m1-demo/checkout:v1`), click **Select**. In the **Select container image from Artifact Registry** panel, expand `us-central1-docker.pkg.dev/<your-project>/m1-demo`, then `checkout`. Select the row tagged `v2`, then click **Select**.

   The image URL changes to `…/m1-demo/checkout@sha256:…` (the v2 digest), and the tab name changes to **Containers \***. At the top right, the page shows **Changes have been made at …** with **Cancel** and **View diff & redeploy**.
3. Click **View diff & redeploy**. The **Review changes to be deployed** panel opens. Under **Container**, the **Image** row shows **Current:** `…/checkout:v1` and **New:** `…/checkout@sha256:…`. The console shows the v2 image by its digest, not its tag, and the digest changes every time `setup.sh` rebuilds the images. If you're not sure you picked v2, click **Close**, then **Select** again and choose the row tagged `v2`.
4. At the bottom of the panel, clear the **Serve this revision immediately** checkbox. It's selected by default, and its help text says 100% of the traffic moves to the new revision.

   > **Important:** This is a canary release, so v2 must start with 0% of the traffic. If you leave the checkbox selected, v2 gets 100% of the traffic as soon as it deploys, which is a full replacement, not a canary. Check that the box is clear before you deploy.
5. Click **Deploy changes**, and wait for the deployment to finish.
6. On the **Revision History** tab, check that the new revision is at 0% traffic. Every user is still on version 1.

> **Note:** The Cloud Run console has no **Edit & deploy new revision** button. You edit the service in its tabs (Containers, Networking, Security, Scaling, and so on). Until you change something, the top right shows **No changes made** and a **Redeploy** button, which just redeploys the current version. After a change, it shows **View diff & redeploy**.

### 4. Tag and Test the New Revision

A tag gives the new revision its own URL, so you can test version 2 directly before any users see it.

> **Note:** You add tags on the **Revision History** tab, not the **Containers** tab. A tag belongs to a revision, so v2 has to be deployed (step 3) before you can tag it.

1. On the **Revision History** tab, find the new revision. Click **+** in its **Revision tags** column, or open its actions menu (⋮) and select **Manage revision URLs (tags)**.
2. Add the tag `canary`, then click **Save**.
3. Copy the new revision URL and open it in a new tab. It looks like `https://canary---checkout-<hash>-uc.a.run.app/`, a different format from the service URL at the top of the page. The page shows `Globomantics Checkout API v2`, while the main service URL still shows `Globomantics Checkout API v1`.
4. Go back to the console tab.

### 5. Send 10% to the Canary

1. On the **Revision History** tab, next to **Revisions**, click **Manage traffic**. The **Manage traffic** panel opens on the right.
2. Select **Split traffic across multiple revisions**. Two rows appear, each with a **Revision** list and a **Traffic** box (%).
3. Set **Revision 1** to the v1 revision (`checkout-00001-…`, marked **Serving**) and **Traffic 1** to **90**.
4. Set **Revision 2** to the v2 revision (`checkout-00002-…`) and **Traffic 2** to **10**. Use **+ Add revision** only if you need a third row.
5. Click **Save**.
6. In the **Traffic** column on the **Revision History** tab, check the 90/10 split: `checkout-00002-…` at **10%** with the `canary` tag, and `checkout-00001-…` at **90%**. The status bar above the tabs reads **Migrating traffic**, with **Updating service** and **Routing traffic** both **Completed**.
7. Open the **Observability** tab, then **Metrics**. Watch request count, request latency and the count of 5xx responses. If latency stays flat and there are no 5xx responses, the canary holds.
8. To see only the canary's logs, open **Observability**, then [**Logs**](https://console.cloud.google.com/run/detail/us-central1/checkout/observability/logs), and filter on the v2 revision name.

> **Check the split from Cloud Shell:** this sends 100 requests to the service URL and counts how many each version answered. If `load.sh` is running, use a different Cloud Shell tab (**+**).
>
> ```bash
> URL=$(gcloud run services describe checkout --region=us-central1 --format='value(status.url)')
> for i in $(seq 100); do curl -s "$URL"; echo; done | sort | uniq -c
> ```
>
> At 90/10 you should see something like:
>
> ```text
>      90 Globomantics Checkout API v1
>      10 Globomantics Checkout API v2
> ```
>
> Each request is routed at random, so 85/15 or 93/7 is normal. To see the exact split Cloud Run has set, run `gcloud run services describe checkout --region=us-central1 --format="yaml(status.traffic)"`. Run the check again after each traffic change in steps 6-8.
>
> There are other ways to check which version answers, such as Metrics Explorer or Logs Explorer in the console. For simplicity, this demo uses only this command.

> **Check the canary for errors:** this lists any errors that v2 logged in the last 10 minutes, while it takes 10% of the traffic.
>
> ```bash
> REV=$(gcloud run services describe checkout --region=us-central1 --format='value(status.latestCreatedRevisionName)')
> gcloud logging read "resource.type=\"cloud_run_revision\" AND resource.labels.revision_name=\"$REV\" AND severity>=ERROR" --limit=20 --freshness=10m
> ```
>
> No output means no errors. Logs can take a minute to arrive, so run the split check first, so v2 has handled some requests.

> **Tip:** The **Manage traffic** panel keeps the option you used last. If it opens on **Send all traffic to one revision**, switch to **Split traffic across multiple revisions** before you change the numbers. The Traffic boxes must add up to 100, or **Save** fails.

### 6. Shift to 50%

1. On the **Revision History** tab, click **Manage traffic**.
2. Make sure **Split traffic across multiple revisions** is selected. Set **Traffic 1** (v1) and **Traffic 2** (v2) to **50**.
3. Click **Save**, then check the 50/50 split in the **Traffic** column.

Each step is a check: if latency or errors move, stop here. If they stay flat, keep going.

> **Check the split from Cloud Shell:** expect about 50 replies from each version.
>
> ```bash
> URL=$(gcloud run services describe checkout --region=us-central1 --format='value(status.url)')
> for i in $(seq 100); do curl -s "$URL"; echo; done | sort | uniq -c
> ```

> **Check the canary for errors:** this lists any errors that v2 logged in the last 10 minutes, now that it takes half the traffic.
>
> ```bash
> REV=$(gcloud run services describe checkout --region=us-central1 --format='value(status.latestCreatedRevisionName)')
> gcloud logging read "resource.type=\"cloud_run_revision\" AND resource.labels.revision_name=\"$REV\" AND severity>=ERROR" --limit=20 --freshness=10m
> ```
>
> No output means no errors. Logs can take a minute to arrive, so run the split check first, so v2 has handled some requests.

### 7. Promote to 100%

1. Click **Manage traffic**.
2. In **Split traffic across multiple revisions**, set **Traffic 2** (v2) to **100** and **Traffic 1** (v1) to **0**. Selecting **Send all traffic to one revision** and choosing v2 also works.
3. Click **Save**. v2 now takes all of the traffic, but v1 is still listed, at 0%. The rollback point doesn't go away when the release finishes.

> **Check the split from Cloud Shell:** expect all 100 replies from `v2`.
>
> ```bash
> URL=$(gcloud run services describe checkout --region=us-central1 --format='value(status.url)')
> for i in $(seq 100); do curl -s "$URL"; echo; done | sort | uniq -c
> ```

### 8. Roll Back to the Prior Revision

Say a problem shows up an hour later. Rollback is one traffic change.

1. Click **Manage traffic**.
2. In **Split traffic across multiple revisions**, set **Traffic 1** (v1) to **100** and **Traffic 2** (v2) to **0**.
3. Click **Save**.
4. On the **Revision History** tab, check that v1 is back at 100%. v2 still exists, at 0%, with its `canary` tag.

Nothing is redeployed and nothing is rebuilt. Version 2 is still there with its tag, so the team can debug it without any users on it.

> **Check the split from Cloud Shell:** expect all 100 replies from `v1` again.
>
> ```bash
> URL=$(gcloud run services describe checkout --region=us-central1 --format='value(status.url)')
> for i in $(seq 100); do curl -s "$URL"; echo; done | sort | uniq -c
> ```

> **Tip:** This is your rollback pattern at any stage of the release, not only after you promote. If something goes wrong at 10%, at 50% or at 100%, open **Manage traffic** and send 100% of the traffic to the first version, the known-good revision. Then work out what went wrong, fix it, and deploy a new candidate the same way: with no traffic first, then a small canary slice.

## Check Your Work from Cloud Shell

You can confirm each step from Cloud Shell. If `load.sh` is running, use a different Cloud Shell tab (**+**).

1. **Set the variables.** Run this after [step 3](#3-deploy-version-2-with-no-traffic) (deploy v2) and [step 4](#4-tag-and-test-the-new-revision) (tag it `canary`):

   ```bash
   URL=$(gcloud run services describe checkout --region=us-central1 --format='value(status.url)')
   CANARY_URL=$(gcloud run services describe checkout --region=us-central1 --format=json | jq -r '.status.traffic[] | select(.tag=="canary") | .url')
   REV=$(gcloud run services describe checkout --region=us-central1 --format='value(status.latestCreatedRevisionName)')
   echo "$URL"; echo "$CANARY_URL"; echo "$REV"
   ```

   You should see the service URL, the tagged URL (`https://canary---checkout-<hash>-uc.a.run.app`) and the v2 revision name. The tagged URL comes from Cloud Run's own list of tags, so it's blank if v2 isn't tagged `canary` yet.

2. **Call v2 through its tagged URL.** This works whatever the traffic split is, even at 0%:

   ```bash
   curl -sS "$CANARY_URL"; echo
   ```

   You should see `Globomantics Checkout API v2`. If you see `curl: (3) URL rejected: Malformed input to a URL function`, `CANARY_URL` is blank. If you see only a blank line, check that v2 is tagged:

   ```bash
   gcloud run services describe checkout --region=us-central1 --format="yaml(status.traffic)"
   ```

   If no entry has `tag: canary`, tag v2 (step 4), then set the variables again. Variables only last for one Cloud Shell tab, so set them again in a new tab too.

3. **Check the split on real traffic.** This sends 100 requests to the service URL and counts the replies from each version:

   ```bash
   for i in $(seq 100); do curl -s "$URL"; echo; done | sort | uniq -c
   ```

   | Step | Expected |
   |---|---|
   | 3. Deploy version 2 with no traffic | 100 `v1` |
   | 5. Send 10% to the canary | about 90 `v1`, about 10 `v2` |
   | 6. Shift to 50% | about 50 of each |
   | 7. Promote to 100% | 100 `v2` |
   | 8. Roll back | 100 `v1` |

   The split is random per request, so 85/15 or 93/7 is normal at 10%.

4. **Check the split Cloud Run has set:**

   ```bash
   gcloud run services describe checkout --region=us-central1 --format="yaml(status.traffic)"
   ```

   At 10%, you should see the v1 revision at `percent: 90` and the v2 revision at `percent: 10` with `tag: canary`. An entry with no `percent` line gets 0%.

5. **Check v2's logs for errors.** Run step 3 first, so v2 has handled some requests:

   ```bash
   gcloud logging read "resource.type=\"cloud_run_revision\" AND resource.labels.revision_name=\"$REV\" AND severity>=ERROR" --limit=20 --freshness=10m
   ```

   No output means no errors. Leave out `AND severity>=ERROR` to see all of v2's requests, with their HTTP status codes.

## If Something Fails

| Problem | Fix |
|---|---|
| `No project set.` | Run `gcloud config set project YOUR_PROJECT_ID`, then run the script again. |
| `Billing account for project '...' is not found` (`UREQ_PROJECT_BILLING_NOT_FOUND`) | Billing isn't linked to the project. See [Requirements](#requirements), then run `bash setup.sh` again. If you just linked it, wait a minute first. |
| `gcloud billing accounts list` shows `Listed 0 items` | Your Google account can't see a billing account. Create one in the console, or get **Billing Account User** on an existing one. Check `gcloud config get-value account` is the account you expect. |
| Billing link fails with a quota error | The billing account has the maximum number of linked projects. Unlink a project you no longer use, or request a quota increase. |
| `PERMISSION_DENIED` when granting roles | You need Owner, or ask someone to grant the three roles in `setup.sh`. If your project already gives the compute service account Editor, delete that loop from `setup.sh`. |
| `gcloud.builds.submit` fails with `PERMISSION_DENIED: The caller does not have permission`, or a build fails with a permission error on storage or Artifact Registry | On a new project, Cloud Build and the role grants take a few minutes to take effect. `setup.sh` retries each build 4 times, 60 seconds apart. If it still fails, wait a few minutes and run `bash setup.sh` again. It's safe to run again. |
| `gcloud run deploy` says `IMAGE` or `REGION` is empty, or `Image '' not found` | The variables aren't set in this Cloud Shell tab. Run `source env.sh` from `m1/setup`, then deploy again. |
| Deploying v1 fails with `allUsers` or an organization policy error | Your organization blocks public services. Use another project. |
| **Observability > Metrics** is empty | `load.sh` isn't running, or hasn't run long enough. Wait a few minutes. |
| A button or label doesn't match these steps | The Cloud Run console changes from time to time. Look for the same action under a nearby button or the ⋮ menu. |

## Run the Demo Again

To run the demo a second time, start from v1 again. You don't need to run `setup.sh` again: the images are still in Artifact Registry.

1. **Get the latest files.** If you've already cloned the repo, update it instead of cloning again:

   ```bash
   cd ~/ps_google_cloud_devops_release_and_rollback_patterns
   git pull
   cd m1/setup
   ```

2. **Stop the load.** If `load.sh` is running, press Ctrl+C in its tab. Requests fail while the service is being replaced.

3. **Reset the service.** This deletes `checkout`, with all of its revisions, its `canary` tag and its traffic split, then deploys v1 fresh:

   ```bash
   bash reset.sh
   ```

   The output ends with one revision, such as `checkout-00001-abc`, and `Ready.` The service URL stays the same.

4. **Start the load again (optional)**, as in [Set Up](#set-up-about-15-min) step 7.

5. **Go back to [step 1](#1-introduce-the-canary-release)** of the demo. Revision names change with every reset, so in [Check Your Work](#check-your-work-from-cloud-shell), set the variables again after you deploy and tag v2.

## Clean Up

First, stop `load.sh` with Ctrl+C if it's running. Then pick the cleanup that fits, and run it from `m1/setup`:

| You're | Run | What it deletes | To start again |
|---|---|---|---|
| Taking a break, and coming back to the demo soon | `bash cleanup.sh` | The `checkout` service. The v1 and v2 images stay, and cost only cents a month to store. | `bash reset.sh` (see [Run the Demo Again](#run-the-demo-again)) |
| Done with the module | `bash cleanup.sh --all` | The `checkout` service and the `m1-demo` image repository | Start from [Set Up](#set-up-about-15-min) step 3 |

To check that nothing is left, run:

```bash
gcloud run services list --region=us-central1
gcloud artifacts repositories list --location=us-central1
```

> **Note:** `setup.sh` also leaves the build source files in a Cloud Storage bucket named `<project>_cloudbuild`, and an hour or two of logs. Both cost next to nothing. To be certain nothing is ever charged, delete the whole project when you're done: **IAM & Admin > Settings > Shut down**, or `gcloud projects delete YOUR_PROJECT_ID`.
