# How it all works

The technical reference for this environment. Day-to-day commands are in the [README](../README.md), and the story behind the decisions is in the [GUIDE](GUIDE.md).

## Contents

- [The big picture](#the-big-picture)
- [Basic concepts](#basic-concepts)
- [The repos](#the-repos)
- [What happens when you run `docker compose up -d`](#what-happens-when-you-run-docker-compose-up--d)
- [Where the images come from](#where-the-images-come-from)
- [Building locally or in GitHub Actions](#building-locally-or-in-github-actions)
- [The `images` workflow](#the-images-workflow)
- [Data: when is the database fresh](#data-when-is-the-database-fresh)
- [Using this environment from a demo repo](#using-this-environment-from-a-demo-repo)
- [Protection: what if something disappears](#protection-what-if-something-disappears)
- [Changing the PrestaShop version](#changing-the-prestashop-version)
- [Troubleshooting](#troubleshooting)
- [FAQ](#faq)

## The big picture

```
                        ┌──────────────────────────────┐
                        │  GitHub: MareDz/prestashop-e2e │
                        │                                │
                        │  docker-compose.yml  (recipe)  │
                        │  docker/prestashop/  (source)  │
                        │  scripts/, backup/clean-db.sql │
                        │  Releases: zip + .tar.gz       │
                        └──────┬──────────────────┬──────┘
                               │                  │
              Run workflow     │                  │  git clone / checkout
                               ▼                  ▼
              ┌──────────────────────┐   ┌──────────────────────────┐
              │  GitHub Actions       │   │  Your machine, or a demo │
              │  (temporary machine)  │   │  repo's CI, with Docker  │
              │  build, test, store   │   │  docker compose up -d    │
              └──────────┬───────────┘   │  http://localhost:8080   │
                         │ push          └────────────▲─────────────┘
                         ▼                            │ pull
              ┌──────────────────────┐                │
              │  GHCR (ghcr.io/maredz)│───────────────┘
              │  ready-made images    │
              └──────────────────────┘
```

In short: this **repo** is the recipe, **GitHub Actions** builds the images and stores them in **GHCR**, and **your machine** (or a demo repo's CI) pulls them and runs the store.

## Basic concepts

| Concept | What it is |
|---|---|
| **Docker** | Runs applications in isolated "boxes", without installing PHP, MySQL and the rest on your computer. |
| **Image** | A frozen, ready-made "machine": Linux, Apache, PHP and the PrestaShop files, all already installed. It never changes. |
| **Container** | A running image. You can start several containers from the same image. |
| **Volume** | Where a container keeps its data (the database, uploaded images) so it survives when the container stops. |
| **Docker Compose** | Reads `docker-compose.yml` and knows which containers to start, how to connect them and how to configure them. |
| **Registry** | An online "warehouse" for images. Docker Hub (`docker.io`) is the default public one, GHCR (`ghcr.io`) is GitHub's. |
| **Tag** | A version name of an image, e.g. `8.2.9` in `prestashop:8.2.9`. In theory the author can republish it with different content. |
| **Digest** | A unique fingerprint of exactly one image (`sha256:...`). It cannot change. |
| **Dockerfile** | Instructions for building an image (which base image, what to install, what to copy). |
| **amd64 / arm64** | Processor architectures. arm64: Apple Silicon Macs. amd64: Intel/AMD, most servers, GitHub Actions. |
| **Fork** | A copy of someone else's GitHub repo on your account. |
| **GitHub Release** | A place in a repo for large files (zip, `.tar.gz`) that do not belong in git. |
| **GitHub Actions** | GitHub's free temporary machines that run automated jobs (workflows) defined in `.github/workflows/`. |
| **SHA256** | A file's fingerprint. If the file changes by even one byte, the fingerprint is completely different. |
| **Smoke test** | A quick check that the application works at all. |
| **Database snapshot** | The saved state of the database at one moment, here right after installation. |

## The repos

| Repo | Role | Do you touch it? |
|---|---|---|
| **[MareDz/prestashop-e2e](https://github.com/MareDz/prestashop-e2e)** | This repo. Everything needed to start the store. No tests. | Yes |
| Demo repos (separate) | Test automation code. They start the store from this repo. | Yes |
| [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker) | Fork of the official Dockerfiles (`PrestaShop/docker`). `docker/prestashop/` was merged from its commit `5351c05`. | No, backup |
| [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource) | Fork of the PrestaShop source code (`PrestaShop/PrestaShop`, branch `8.2.x`). | No, backup |

To run the store you need **only this repo and Docker**. The forks are there only in case the original code is ever needed.

## What happens when you run `docker compose up -d`

1. Docker reads `docker-compose.yml` from the current folder.
2. It sees two services, `db` (MySQL) and `prestashop`, and the images they need (`ghcr.io/maredz/...`).
3. If an image is not available locally, it pulls it from GHCR, or builds it from `docker/prestashop/` if the pull fails.
4. It starts `db` first and waits until the database responds (healthcheck).
5. It starts `prestashop`. On the **first** start PrestaShop installs itself into the database and adds the demo products (`PS_INSTALL_AUTO: 1`). The admin account comes from `ADMIN_MAIL` and `ADMIN_PASSWD`. This takes a few minutes.
6. Port 80 inside the container is exposed as `localhost:8080` on your machine.

Every later start skips steps 3 and 5, so it takes a few seconds.

## Where the images come from

Everything the store needs is stored on our side, in three independent places.

**1. GHCR** (the main place, used by `docker-compose.yml`). All packages are public:

| Image | What it is |
|---|---|
| `ghcr.io/maredz/prestashop:8.2.9` | Built from `docker/prestashop/` in this repo, amd64 and arm64 |
| `ghcr.io/maredz/prestashop:8.2.9-upstream` | Copy of the official `prestashop/prestashop:8.2.9` |
| `ghcr.io/maredz/mysql:8.0.46` | Copy of the official `mysql:8.0.46` |
| `ghcr.io/maredz/php:8.1-apache-bookworm` | Copy of the official PHP base image, used by our build |

**2. GitHub Releases** in this repo:

| Release | Contents |
|---|---|
| [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9) | `images-amd64.tar.gz` and `images-arm64.tar.gz`: the PrestaShop and MySQL images as files |
| [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9) | The official PrestaShop 8.2.9 zip, SHA256 `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d` |

**3. Source** in this repo: `docker/prestashop/Dockerfile` with all its scripts. Compared to the original Dockerfiles in the `PrestaDocker` fork:
- the zip is downloaded from our `prestashop-8.2.9` Release, not from PrestaShop's server
- the build verifies the zip's SHA256 and fails if the file changed
- the PHP base image is set with the `PHP_IMAGE` build argument, defaulting to our GHCR copy

## Building locally or in GitHub Actions

Both use the **same** Dockerfile and produce the same image.

| | Locally | GitHub Actions |
|---|---|---|
| Command | `docker compose build prestashop` | Actions → images → Run workflow |
| Needs Docker on your machine | Yes | No |
| Where the image ends up | Only on your machine | In GHCR, available to everyone |
| Architecture | Only yours (e.g. arm64 on a Mac) | amd64 and arm64 |
| When to use it | GHCR is not available, or you are testing a Dockerfile change | Once, and again only when you change the version or the Dockerfile |

Day to day you **build nothing**: `docker compose up -d` just pulls the ready-made image from GHCR.

GitHub Actions is used because Docker is not allowed on the work laptop, and the images have to be built and stored somewhere.

## The `images` workflow

File: [`.github/workflows/images.yml`](../.github/workflows/images.yml). It only runs manually: **GitHub → Actions → images → Run workflow**.

GitHub lends a temporary Linux machine and runs these jobs in order:

| Job | What it does |
|---|---|
| `mirror` | Copies the official images to our GHCR: `mysql:8.0.46`, `php:8.1-apache-bookworm` and `prestashop:8.2.9` (as `8.2.9-upstream`). Sources are pinned by digest. Skips the ones that already exist. |
| `build` | Builds `ghcr.io/maredz/prestashop:8.2.9` from `docker/prestashop/`, for amd64 and arm64. arm64 runs through emulation and takes about half an hour. **Skipped if the image already exists**, so a re-run never replaces the verified image. To build and overwrite it on purpose, check **rebuild** in the Run workflow dialog. |
| `smoke` | Starts the store with the GHCR images (once with our build, once with `8.2.9-upstream`), checks that the store and admin respond, takes a clean database snapshot and commits it if it does not exist yet. |
| `archive` | Saves the images as `.tar.gz` in the Release `images-8.2.9`, one file per architecture, each containing only its own platform. Replaces the files from a previous run. |

When the workflow finishes, the temporary machine is deleted.

The workflow **does not host** the store. The store lived on the temporary machine for a few minutes, only to check that it works. The result is stored images and files:

| Where | What to check |
|---|---|
| **Actions** tab | All jobs are green. The `smoke` job log shows `Store: 200` and `Admin: 200` or `302`. |
| **Packages** (on the profile) | `prestashop`, `mysql`, `php` |
| **Releases** | `images-8.2.9` with two `.tar.gz` files |
| **Repo** | `backup/clean-db.sql` |

### Packages must be public

New GHCR packages are **private**. To let other machines and CI pull them without logging in: **Packages → package → Package settings → Change visibility → Public**, for `prestashop`, `mysql` and `php`. They are public now.

If a package is private, every machine needs `docker login ghcr.io -u MareDz` with a GitHub token that has the `read:packages` scope.

If the `mirror` job fails with `403 denied`: a package exists in GHCR that is not linked to this repo, so the workflow has no write access. In that package's settings, under **Manage Actions access**, add the repo `prestashop-e2e` with the Write role, or delete the package if it is empty. The workflow adds the `org.opencontainers.image.source` annotation to new copies so GitHub links them to the repo automatically.

## Data: when is the database fresh

The database and the store's files live in Docker volumes (`db_data`, `ps_data`), not in the containers. That is why they survive a stop.

| What you do | Database |
|---|---|
| `docker compose down`, then `up -d` | Stays as it was |
| Restart the computer or quit Docker | Stays |
| `./scripts/db-reset.sh` | Goes back to the clean state from `backup/clean-db.sql`, in a few seconds |
| `docker compose down -v` | Everything is deleted, the next `up -d` does a fresh install (a few minutes) |

Tests "dirty" the database (new customers, orders), so a demo should run `./scripts/db-reset.sh` before each test run.

The other scripts in `scripts/`:
- `db-snapshot.sh` creates `backup/clean-db.sql`. The workflow already did this, so you only need it after a version change.
- `save-images.sh` saves the GHCR images as `.tar.gz` files for both architectures. The workflow already does this.

## Using this environment from a demo repo

The tests live in separate demo repos. They expect the store at `http://localhost:8080` and the admin at `http://localhost:8080/admin-dev`.

**Locally:** start the store in this repo with `docker compose up -d`, then run the demo's tests.

**In a demo repo's GitHub Actions workflow:** check out this repo next to the demo, start the store, wait for it and reset the database:

```yaml
- name: Check out the PrestaShop environment
  uses: actions/checkout@v4
  with:
    repository: MareDz/prestashop-e2e
    ref: main            # better: a commit SHA or tag, so the demo is not affected by changes here
    path: prestashop-e2e

- name: Start PrestaShop
  working-directory: prestashop-e2e
  run: |
    docker compose up -d --no-build
    for i in $(seq 1 60); do
      curl -sf -o /dev/null http://localhost:8080/ && break
      sleep 10
    done
    ./scripts/db-reset.sh
```

`--no-build` makes sure the ready-made GHCR images are used. No login is needed because the packages are public.

Pin `ref` to a commit SHA or a tag of this repo. Then a change here (for example a new PrestaShop version) reaches a demo only when the demo updates its `ref`.

## Protection: what if something disappears

The goal is that the store keeps working even if PrestaShop removes everything of theirs:

| Backup | Where | Covers |
|---|---|---|
| Ready-made images | GHCR `ghcr.io/maredz/...` | Images deleted from Docker Hub |
| `.tar.gz` of the images | Release `images-8.2.9` | Losing GHCR as well |
| Image source | `docker/prestashop/` in the repo | Building from scratch, with nothing from PrestaShop's side |
| PrestaShop zip | Release `prestashop-8.2.9` (SHA256 verified) | The zip deleted from PrestaShop's server |
| Recipe | This repo on GitHub | Losing your laptop |
| Code | The forks `PrestaDocker` and `PrestaShopSource` | Their GitHub repos deleted |

### Scenarios

**PrestaShop deletes the image from Docker Hub.** Nothing changes. We use our GHCR copies.

**PrestaShop deletes the zip and the repos too.** Nothing changes. The image is built from `docker/prestashop/`, and the zip is in our release.

**GHCR disappears (or your account loses the packages).** Download the `.tar.gz` from the Release `images-8.2.9` and load it:

```bash
gunzip -c images-arm64.tar.gz | docker load   # Apple Silicon
gunzip -c images-amd64.tar.gz | docker load   # Intel, Windows, CI
docker compose up -d
```

**Both GHCR and the release disappear.** Build the image from source, using the official images on Docker Hub instead of our copies:

```bash
docker compose build --build-arg PHP_IMAGE=php:8.1-apache-bookworm prestashop
MYSQL_IMAGE=mysql:8.0.46 docker compose up -d
```

**Re-running the workflow after a loss:** the `mirror` job copies the originals from Docker Hub. If both the originals and our GHCR packages were gone, the workflow would not get past `mirror`. In that case use the `.tar.gz` files or a local build.

### The only thing not under our control

A build from source still downloads Debian packages (`apt-get install`) and uses the official `php` image. These are basic, very widely used sources and realistically will not disappear. The ready-made images (GHCR and `.tar.gz`) do not depend even on that.

## Changing the PrestaShop version

Do this rarely and deliberately, because a new version can change pages and break tests in the demo repos.

1. Download the new zip from `https://api.prestashop-project.org/assets/prestashop/<version>/prestashop.zip`, compute `shasum -a 256`, and upload it as a new Release `prestashop-<version>`.
2. In `docker/prestashop/Dockerfile` change `PS_VERSION`, `PS_ZIP_URL` and `PS_ZIP_SHA256`. If the new version needs a different PHP version or other steps, compare with the matching Dockerfile in the `PrestaDocker` fork (after syncing the fork with the original).
3. Find every place with the old version and change it:

   ```bash
   grep -rn "8.2.9" --exclude-dir=.git .
   ```

   That is `docker-compose.yml`, the workflow, `scripts/save-images.sh` and the documentation.
4. Delete `backup/clean-db.sql` so the workflow creates a new snapshot.
5. Run the `images` workflow and check that everything is green. With a new tag the build runs anyway; check **rebuild** only if you are rebuilding a tag that already exists.
6. Update `ref` in the demo repos when they are ready for the new version.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `command not found: docker` | Docker is not installed or not running. Open Docker Desktop / Rancher, or run `colima start`. |
| `Cannot connect to the Docker daemon` | The Docker app is not running. Start it and wait until it says "Engine running". |
| `localhost:8080` does not open right after `up -d` | The install is still running. Follow `docker compose logs -f prestashop`. |
| `port is already allocated` | Something else uses port 8080. In `docker-compose.yml` change `"8080:80"` to e.g. `"8081:80"` and `PS_DOMAIN` to `localhost:8081`, then `docker compose down -v` and `up -d`. PrestaShop stores its domain in the database, so a fresh install is needed. |
| `denied` or `unauthorized` when pulling images | A GHCR package is not public. See [Packages must be public](#packages-must-be-public). |
| The store works, but the data is "weird" from old tests | `./scripts/db-reset.sh` |
| Everything is broken and you do not know why | `docker compose down -v`, then `docker compose up -d` (fresh install) |
| The `images` workflow failed | Open the run on GitHub, expand the red step and read the last lines of the log. For `403 denied` see [Packages must be public](#packages-must-be-public). |

## FAQ

**Do I need Docker to run the store?**
Yes, on the machine where you run it. GitHub Actions only builds and stores the images.

**Which Docker should I install?**
Docker Desktop is free for personal use and small businesses; larger companies need a paid license. Colima (no graphical interface) and Rancher Desktop (with one) are free and work the same way with `docker compose`. On macOS with Homebrew: `brew install --cask docker-desktop`, or `brew install colima docker docker-compose` and `colima start --cpu 4 --memory 6`.

**Why can't I have Docker on the work laptop?**
The device management system automatically removed Docker Desktop. Ask IT whether Colima or Rancher Desktop is allowed.

**Can I change the admin email, password or URL?**
Yes: `ADMIN_MAIL`, `ADMIN_PASSWD` and `PS_FOLDER_ADMIN` in `docker-compose.yml`, then `docker compose down -v` and `up -d`. The snapshot `backup/clean-db.sql` contains the old admin account, so take a new snapshot afterwards with `./scripts/db-snapshot.sh`. The current credentials are public in this repo, so use them only locally.

**How do I see exactly which image I am using?**

```bash
docker compose images
docker image inspect ghcr.io/maredz/prestashop:8.2.9 --format '{{json .RepoDigests}}'
```
