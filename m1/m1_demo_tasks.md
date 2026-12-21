# Select Release Patterns for a Delivery Scenario

> **Note:** Globomantics is a fictional company. Fictional names only; no affiliation with or endorsement by any real company.

This page is the complete run sheet for the console portion of Module 1, clip 5. All of it is screen capture in the Google Cloud console. You choose a release pattern for the Globomantics Checkout API, then run it in the Cloud Run console. You mark the rollback point, deploy a new revision with no traffic, tag and test it, and ramp traffic from 10% to 50% to 100%. Then you roll back to the prior revision.

- **Target:** about 6 min of screen capture, edited. With the recorded slides 16-20 (about 2 min), clip 5 runs about 8 min.
- **On screen:** Cloud Run console only
- **Infrastructure:** one Cloud Run service, `checkout`, and the `m1-demo/checkout:v1` and `m1-demo/checkout:v2` images in Artifact Registry. The scripts in `m1/setup` create all of it. See [README.md](README.md).

**Do** is what you do on screen. **Say** is narration.

## Set Up

Do all of this off camera. Part A runs once per project. Part B runs before every take.

### Requirements

Check all of these before you run anything. `setup.sh` stops at its first command if billing isn't linked.

| Requirement | How to check | If it's missing |
|---|---|---|
| A Google Cloud project, selected in Cloud Shell | `gcloud config get-value project` prints your project ID | `gcloud config set project YOUR_PROJECT_ID` |
| An open billing account you can use | `gcloud billing accounts list` shows an account with `OPEN: True` | Create one at **Billing > Create account** in the console. The command line can't create one. If someone else owns the account, ask them to grant you **Billing Account User** on it. |
| Billing linked to the project | `gcloud billing projects describe $(gcloud config get-value project) --format='value(billingEnabled)'` prints `True` | `gcloud billing projects link $(gcloud config get-value project) --billing-account=ACCOUNT_ID`, using the `ACCOUNT_ID` from the list |
| Owner role on the project | You created the project, or **IAM & Admin > IAM** lists you as Owner | Ask the project owner. Without Owner, you need rights to enable APIs, create Artifact Registry repositories, grant IAM roles and deploy to Cloud Run. |
| Public Cloud Run services allowed | No organization policy blocks `allUsers`. Personal Gmail projects have no organization, so they're fine. | Use a project outside the organization, or one without that policy. |

The demo costs a few cents: Cloud Run scales to zero and the images are small. Run `bash cleanup.sh --all` when you're done with the module.

### A. One-time setup (about 10 min)

1. **Get the files into Cloud Shell.** Open [Cloud Shell](https://shell.cloud.google.com). Either clone the course repo, or use **More (⋮) > Upload > Folder** to upload `m1/setup`. Then go to the folder:

   ```bash
   cd ~/setup   # the folder that holds setup.sh; if you cloned the repo, ~/<repo>/m1/setup
   ls
   ```

   You should see `cleanup.sh  cloudbuild.yaml  Dockerfile  env.sh  load.sh  main.py  reset.sh  setup.sh`.

2. **Check your project.** The scripts use your current `gcloud` project, so there's nothing to edit. Check that it's the right one:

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
   Done. Images: us-central1-docker.pkg.dev/<project>/m1-demo/checkout:v1 and ...:v2. Next: bash reset.sh
   ```

   It's safe to run again if it fails partway.

4. **Check the images.** You should see two rows for `checkout`, one tagged `v1` and one tagged `v2`:

   ```bash
   source env.sh
   gcloud artifacts docker images list $REGION-docker.pkg.dev/$PROJECT_ID/$REPO --include-tags
   ```

### B. Before every take (about 2 min, plus 10 min of load)

1. **Reset the service.** This deletes `checkout` if it exists and deploys v1 fresh:

   ```bash
   bash reset.sh
   ```

   The output ends with one revision, such as `checkout-00001-abc`, and `Ready.`

2. **Check v1 responds.** Open the service URL that `reset.sh` printed, or run:

   ```bash
   curl $(gcloud run services describe checkout --region=us-central1 --format='value(status.url)')
   ```

   You should see `Globomantics Checkout API v1`.

3. **Start the load.** Open a second Cloud Shell tab (**+**), go to the same folder, and run:

   ```bash
   bash load.sh
   ```

   Leave it running, off screen, for at least 10 minutes before you record, so **Observability > Metrics** shows data. It prints one line and then stays quiet.

4. **Set up the browser.** Set the zoom to 125-150%, close unrelated tabs, and turn off notifications. Open **Cloud Run > Services > checkout > Revision History**. Check that there's one revision at 100% traffic.

5. **Dry run (first take only).** Run through all of the steps below once without recording. Console labels change from time to time, so check that each button and field matches what you see. Look for **Manage revision URLs (tags)** first. Then run `bash reset.sh` again, so the take starts clean.

### If Something Fails

| Problem | Fix |
|---|---|
| `No project set.` | Run `gcloud config set project YOUR_PROJECT_ID`, then run the script again. |
| `Billing account for project '...' is not found` (`UREQ_PROJECT_BILLING_NOT_FOUND`) | Billing isn't linked to the project. See [Requirements](#requirements), then run `bash setup.sh` again. If you just linked it, wait a minute first. |
| `gcloud billing accounts list` shows `Listed 0 items` | Your Google account can't see a billing account. Create one in the console, or get **Billing Account User** on an existing one. Check `gcloud config get-value account` is the account you expect. |
| Billing link fails with a quota error | The billing account has the maximum number of linked projects. Unlink a project you no longer use, or request a quota increase. |
| `PERMISSION_DENIED` when granting roles | You need Owner, or ask someone to grant the three roles in `setup.sh`. If your project already gives the compute service account Editor, delete that loop from `setup.sh`. |
| `gcloud.builds.submit` fails with `PERMISSION_DENIED: The caller does not have permission`, or a build fails with a permission error on storage or Artifact Registry | On a new project, Cloud Build and the role grants take a few minutes to take effect. `setup.sh` retries each build 4 times, 60 seconds apart. If it still fails, wait a few minutes and run `bash setup.sh` again. |
| `reset.sh` fails with `allUsers` or an organization policy error | Your organization blocks public services. Use another project. |
| **Observability > Metrics** is empty | `load.sh` isn't running, or hasn't run long enough. Wait a few minutes. |

## Steps

### Present the Brief (about 25 s)

**Do:** Start on the `checkout` service's **Revision History** tab. Point to the single revision taking 100% of traffic.

**Say:**

> Globomantics is a fictional company. Fictional names only; no affiliation with or endorsement by any real company.
>
> Here's the brief. Globomantics runs its Checkout API on Cloud Run. Right now, one revision, running version 1, serves all of the traffic. Version 2 is ready to ship. Checkout is latency-sensitive, and it needs fast rollback.

### Choose the Pattern (about 45 s)

**Do:** Stay on the **Revision History** tab.

**Say:**

> Let's run the three criteria. Checkout takes payments, so the change risk is high. But traffic is steady, so errors show up within minutes, and validation is fast. It's latency-sensitive, so if something goes wrong, we need to recover quickly. And on Cloud Run, we can split traffic between revisions natively.
>
> High risk, splittable traffic, and fast validation point to traffic-shifting, starting with a small canary slice: canary, then shift.

> **Tip:** The decision worksheet is in the course repo at `m1/decision_worksheet.md`. You can mention that learners can use it to score their own services.

### Mark the Rollback Point (about 30 s)

**Do:**

1. On the **Revision History** tab, select the v1 revision (for example, `checkout-00001-xxx`). Its details open below the list.
2. Point to the revision name, then to **Image**. It shows `m1-demo/checkout@sha256:…`: the v1 image, pinned by its digest rather than its tag.

**Say:**

> Before we ship anything, we mark the rollback point. This is it: this revision, running the version 1 image, pinned to an exact digest. Cloud Run keeps it after we deploy, so we can always move traffic back to it. Note its name, because that's what we'll roll back to.

> **Tip:** The list shows the traffic as **100% (to latest)**. That means traffic follows whichever revision is newest. Because you clear **Serve this revision immediately** in the next step, Cloud Run pins the traffic to this revision instead, so v2 starts at 0%. Check this in the dry run.

### Deploy Version 2 with No Traffic (about 35 s)

**Do:**

1. Click **Edit & deploy new revision**.
2. Next to **Container image URL**, click **Select**. Choose **Artifact Registry**, open `m1-demo`, then `checkout`, and select the `v2` tag.
3. Clear the **Serve this revision immediately** checkbox.
4. Click **Deploy**. Cut the wait out in editing.
5. Back on the **Revision History** tab, show the new revision at 0% traffic.

**Say:**

> First, we deploy version 2, but we clear Serve this revision immediately. The new revision is up and running, but it gets none of the traffic. Every user is still on version 1.

### Tag and Test the New Revision (about 35 s)

**Do:**

1. On the **Revision History** tab, open the actions menu (⋮) for the new revision and select **Manage revision URLs (tags)**.
2. Add the tag `canary`, then click **Save**.
3. Copy the new revision URL, which starts with `https://canary---checkout-` (the tagged URL uses a different format from the service URL at the top of the page), and open it in a new tab. Show that version 2 responds.
4. Go back to the console tab.

**Say:**

> Next, we tag the new revision. The tag gives it its own URL, so we can test version 2 directly before any users see it.

### Send 10% to the Canary (about 50 s)

**Do:**

1. Click **Manage traffic**.
2. Set the v1 revision to **90** and the v2 revision to **10**.
3. Click **Save**.
4. On the **Revision History** tab, show the 90/10 split.
5. Open the **Observability** tab, then **Metrics**. Point to request count, request latency and the count of 5xx responses.

**Say:**

> Now the canary: 10% of real traffic goes to version 2. Because traffic is steady, this small slice tells us quickly whether the release is good. Here's where we watch: request latency, and errors. Latency is flat, and there are no 5xx responses. The canary holds, so we shift more traffic.

### Shift to 50% (about 30 s)

**Do:**

1. Go back to the **Revision History** tab and click **Manage traffic**.
2. Set both revisions to **50**.
3. Click **Save**, then show the 50/50 split.

**Say:**

> Half the traffic now. Each step is a check: if latency or errors move, we stop here. If they stay flat, we keep going.

### Promote to 100% (about 30 s)

**Do:**

1. Click **Manage traffic**.
2. Set the v2 revision to **100** and the v1 revision to **0**.
3. Click **Save**, then show v2 taking all traffic. Point out that v1 is still listed, at 0%.

**Say:**

> The release looks healthy, so version 2 takes all of the traffic. But look: version 1 is still here. The rollback point doesn't go away when the release finishes.

### Roll Back to the Prior Revision (about 40 s)

**Do:**

1. Click **Manage traffic**.
2. Set the v1 revision to **100** and the v2 revision to **0**.
3. Click **Save**.
4. On the **Revision History** tab, show v1 back at 100%. Point out that v2 still exists, at 0%, with its `canary` tag.

**Say:**

> Now say a problem shows up an hour later. Rollback is one traffic change: everything goes back to version 1, the rollback point we marked before we shipped. Nothing is redeployed and nothing is rebuilt. Version 2 is still here with its tag, so the team can debug it without any users on it.

### Wrap Up (about 45 s)

**Do:** Hold on the **Revision History** tab for a few seconds.

**Say:**

> That's the pattern in practice: deploy with no traffic, test on a tagged URL, send a small canary slice, shift in steps, then promote or roll back. Not every service gets this pattern. Globomantics' Orders service on GKE has a schema migration in progress and is slow to validate, so it gets a staged rollout instead, one cluster or region at a time. The principle is the same: mark your rollback points first.
>
> Choosing a pattern is one thing; making sure every release follows it is another. In the next module, you'll build a pipeline that enforces the choice.

## Timing

| Step | Time |
|---|---|
| Present the brief | 25 s |
| Choose the pattern | 45 s |
| Mark the rollback point | 30 s |
| Deploy version 2 with no traffic | 35 s |
| Tag and test the new revision | 35 s |
| Send 10% to the canary | 50 s |
| Shift to 50% | 30 s |
| Promote to 100% | 30 s |
| Roll back to the prior revision | 40 s |
| Wrap up | 45 s |
| **Console demo** | **about 6 min** |
| Recorded slides 16-20 | about 2 min |
| **Clip 5 total** | **about 8 min** |

To land closer to 7 minutes, cut **Present the brief** and the Module 2 lead-in at the end of **Wrap up**, because your slides already cover both.

## Clean Up

After recording, stop `load.sh` with Ctrl+C, then run this from `m1/setup`. Add `--all` to delete the `m1-demo` image repository too.

```bash
bash cleanup.sh
```

## Check Before Recording

- [ ] `setup.sh` has run, and `m1-demo/checkout:v1` and `v2` are in Artifact Registry.
- [ ] `reset.sh` has run: the `checkout` service has one revision, v1, taking 100% of traffic.
- [ ] `load.sh` has been running for at least 10 minutes, and **Observability > Metrics** shows data.
- [ ] The Globomantics notice is spoken at the start.
- [ ] Every button and field named on this page matches the console in your dry run.
- [ ] The worksheet path `m1/decision_worksheet.md` matches the Resources slide in Module 3.
- [ ] Run `cleanup.sh` after recording.
