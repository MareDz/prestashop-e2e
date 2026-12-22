# How it all works

An explanation of the whole setup, for when you forget. Day-to-day commands are in the [README](../README.md).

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
              Run workflow     │                  │  git clone
                               ▼                  ▼
              ┌──────────────────────┐   ┌──────────────────────────┐
              │  GitHub Actions       │   │  Your machine with Docker │
              │  (temporary machine)  │   │                          │
              │  build, test, store   │   │  docker compose up -d    │
              └──────────┬───────────┘   │  http://localhost:8080   │
                         │ push          └────────────▲─────────────┘
                         ▼                            │ pull
              ┌──────────────────────┐                │
              │  GHCR (ghcr.io/maredz)│───────────────┘
              │  ready-made images    │
              └──────────────────────┘
```

In short: the **repo** is the recipe, **GitHub Actions** builds the images and stores them in **GHCR**, and **your machine** pulls them and runs the application.

## Basic concepts

| Concept | What it is |
|---|---|
| **Image** | A frozen, ready-made "machine": Linux, Apache, PHP and the PrestaShop files, all already installed. It never changes. |
| **Container** | A running image. You can start several containers from the same image. |
| **Volume** | Where a container keeps its data (the database, uploaded images) so it survives when the container stops. |
| **Docker Compose** | A tool that reads `docker-compose.yml` and knows which containers to start, how to connect them and how to configure them. |
| **Registry** | An online "warehouse" for images. Docker Hub (`docker.io`) is the default public one, GHCR (`ghcr.io`) is GitHub's. |
| **Tag** | A version name of an image, e.g. `8.2.9` in `prestashop:8.2.9`. In theory the author can republish it with different content. |
| **Digest** | A unique fingerprint of exactly one image (`sha256:...`). It cannot change. |
| **Dockerfile** | Instructions for building an image (which base image, what to install, what to copy). |
| **GitHub Release** | A place in a repo for large files (zip, `.tar.gz`) that do not belong in git. |

## The three repos and what they are for

| Repo | Role | Do you touch it? |
|---|---|---|
| **[MareDz/prestashop-e2e](https://github.com/MareDz/prestashop-e2e)** | The main repo. Everything you need to run the application is here. Later the tests too. | Yes, every day |
| [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker) | Fork of the official Dockerfiles. `docker/prestashop/` was merged from it. | No, backup |
| [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource) | Fork of the PrestaShop source code (branch `8.2.x`). | No, backup |

To run the application you need **only `prestashop-e2e` and Docker**. The forks are there only in case the original code is ever needed.

## What happens when you run `docker compose up -d`

1. Docker reads `docker-compose.yml` from the current folder.
2. It sees two services, `db` (MySQL) and `prestashop`, and the images they need (`ghcr.io/maredz/...`).
3. If an image is not available locally, it pulls it from GHCR, or builds it from `docker/prestashop/` if the pull fails.
4. It starts `db` first and waits until the database responds (healthcheck).
5. It starts `prestashop`. On the **first** start PrestaShop installs itself into the database and adds the demo products (`PS_INSTALL_AUTO: 1`). This takes a few minutes.
6. Port 80 inside the container is exposed as `localhost:8080` on your machine.

Every later start skips steps 3 and 5, so it takes a few seconds.

## Building locally or in GitHub Actions

Both use the **same** Dockerfile (`docker/prestashop/Dockerfile`) and produce the same image.

| | Locally | GitHub Actions |
|---|---|---|
| Command | `docker compose build prestashop` | Actions → images → Run workflow |
| Needs Docker on your machine | Yes | No |
| Where the image ends up | Only on your machine | In GHCR, available to everyone |
| Architecture | Only yours (e.g. arm64 on a Mac) | amd64 and arm64 |
| When to use it | GHCR is not available, or you are testing a Dockerfile change | Once, and again only when you change the version |

Day to day you **build nothing**: `docker compose up -d` just pulls the ready-made image from GHCR.

GitHub Actions is used because Docker is not allowed on the work laptop, and the images have to be built and stored somewhere.

## The `images` workflow

File: [`.github/workflows/images.yml`](../.github/workflows/images.yml). It only runs manually: **GitHub → Actions → images → Run workflow**.

GitHub lends a temporary Linux machine and runs 4 jobs in order:

| Job | What it does |
|---|---|
| `mirror` | Copies the official images to our GHCR: `mysql:8.0.46`, `php:8.1-apache-bookworm` and `prestashop:8.2.9` (as `8.2.9-upstream`). Sources are pinned by digest. Skips the ones that already exist. |
| `build` | Builds `ghcr.io/maredz/prestashop:8.2.9` from `docker/prestashop/`, for amd64 and arm64. arm64 runs through emulation and takes about half an hour. |
| `smoke` | Starts the store with the GHCR images, checks that the store and admin respond, takes a clean database snapshot and commits it if it does not exist yet. |
| `archive` | Saves the images as `images-amd64.tar.gz` and `images-arm64.tar.gz` in the Release `images-8.2.9`. |

When the workflow finishes, the temporary machine is deleted.

### Where do I see the application after the workflow?

**Nowhere.** The workflow does not host the application. The store lived on the temporary machine for a few minutes, only to check that it works.

The result of the workflow is not a website but **stored images and files**:

| Where | What to check |
|---|---|
| **Actions** tab | All jobs are green. The `smoke` job log shows `Store: 200` and `Admin: 200` or `302`. |
| **Packages** (on the profile) | `prestashop`, `mysql`, `php` |
| **Releases** | `images-8.2.9` with two `.tar.gz` files |
| **Repo** | `backup/clean-db.sql` |

You only see the application on the machine where you run `docker compose up -d`.

### Packages must be public

After the first workflow run, the GHCR packages are **private**. To let other machines and CI pull them without logging in: **Packages → package → Package settings → Change visibility → Public**, for `prestashop`, `mysql` and `php`.

If you keep them private, every machine needs this before starting:

```bash
docker login ghcr.io -u MareDz
```

with a GitHub token that has the `read:packages` scope.

If the `mirror` job fails with `403 denied`: a package exists in GHCR that is not linked to this repo. In that package's settings, under **Manage Actions access**, add the repo `prestashop-e2e` with the Write role, or delete the package if it is empty. The workflow adds the `org.opencontainers.image.source` annotation to new copies so GitHub links them to the repo automatically.

## Data: when is the database "fresh"

The database and the store's files live in Docker volumes (`db_data`, `ps_data`), not in the containers. That is why they survive a stop.

| What you do | Database |
|---|---|
| `docker compose down`, then `up -d` | Stays as it was |
| Restart the computer or quit Docker | Stays |
| `./scripts/db-reset.sh` | Goes back to the clean state from `backup/clean-db.sql`, in a few seconds |
| `docker compose down -v` | Everything is deleted, the next `up -d` does a fresh install (a few minutes) |

Tests "dirty" the database (new customers, orders). That is why you run `./scripts/db-reset.sh` before a test run.

## Protection: what if something disappears

The goal is that the application keeps working even if PrestaShop removes everything of theirs. There are several layers of backup:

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

**Both GHCR and the release disappear.** Build the image from source:

```bash
docker compose build --build-arg PHP_IMAGE=php:8.1-apache-bookworm prestashop
MYSQL_IMAGE=mysql:8.0.46 docker compose up -d
```

Here `PHP_IMAGE` and `MYSQL_IMAGE` point to the official images on Docker Hub instead of our copies.

**Note on re-running the workflow:** the `mirror` job copies the originals from Docker Hub. If both the originals and our GHCR packages were gone, the workflow would not get past `mirror`. In that case use the `.tar.gz` files or a local build.

### The only thing not under our control

A build from source still downloads Debian packages (`apt-get install`) and uses the official `php` image. These are basic, very widely used sources and realistically will not disappear. The ready-made images (GHCR and `.tar.gz`) do not depend even on that.

## Changing the PrestaShop version

Do this rarely and deliberately, because a new version can change pages and break tests.

1. Download the new zip from `https://api.prestashop-project.org/assets/prestashop/<version>/prestashop.zip`, compute `shasum -a 256`, and upload it as a new Release `prestashop-<version>`.
2. In `docker/prestashop/Dockerfile` change `PS_VERSION`, `PS_ZIP_URL` and `PS_ZIP_SHA256`. If the new version needs a different PHP version or other steps, compare with the matching Dockerfile in the `PrestaDocker` fork (after syncing the fork with the original).
3. Find every place with the old version and change it:

   ```bash
   grep -rn "8.2.9" --exclude-dir=.git .
   ```

   That is `docker-compose.yml`, the workflow, `scripts/save-images.sh` and the documentation.
4. Delete `backup/clean-db.sql` so the workflow creates a new snapshot.
5. Run the `images` workflow and check that everything is green.

## FAQ

**Do I need Docker to run the application?**
Yes, on the machine where you run it. GitHub Actions only builds and stores the images.

**Why can't I have Docker on the work laptop?**
The device management system automatically removed Docker Desktop. For large companies Docker Desktop requires a paid license. Ask IT whether Colima or Rancher Desktop is allowed.

**Why both amd64 and arm64?**
Apple Silicon Macs are arm64, while GitHub Actions, most servers and Windows/Intel machines are amd64. An image for the wrong architecture either does not run or runs slowly through emulation.

**Port 8080 is taken.**
In `docker-compose.yml` change `"8080:80"` to e.g. `"8081:80"` and `PS_DOMAIN` to `localhost:8081`, then `docker compose down -v` and `up -d`. PrestaShop stores its domain in the database, so a fresh install is needed.

**How do I see exactly which image I am using?**

```bash
docker compose images
docker image inspect ghcr.io/maredz/prestashop:8.2.9 --format '{{json .RepoDigests}}'
```
