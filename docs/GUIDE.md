# Guide: a PrestaShop environment for a test automation demo

This document is for someone seeing the project **for the first time**. It explains the goal, what was done, **why** it was done this way, and how to run everything from scratch.

- For day-to-day commands: [README](../README.md)
- For technical details and recovery scenarios: [HOW-IT-WORKS.md](HOW-IT-WORKS.md)

---

## Contents

1. [Goal](#1-goal)
2. [The problem we are solving](#2-the-problem-we-are-solving)
3. [Choosing the application](#3-choosing-the-application)
4. [Basic concepts before you continue](#4-basic-concepts-before-you-continue)
5. [What we did and why, step by step](#5-what-we-did-and-why-step-by-step)
6. [What the end result looks like](#6-what-the-end-result-looks-like)
7. [Guide: running it from scratch](#7-guide-running-it-from-scratch)
8. [When something does not work](#8-when-something-does-not-work)
9. [What comes next](#9-what-comes-next)
10. [Glossary](#10-glossary)

---

## 1. Goal

Build a **Python test automation demo**, with UI and API tests, against a realistic web store.

The main requirement: **the application under test must be fully under our control.** The demo has to keep working a year from now, no matter what the application's authors do.

## 2. The problem we are solving

There are many public websites for practicing automation. The problem is that they are **someone else's websites**:

- The owner can shut them down, change them or stop maintaining them.
- Many have no public source code, so you cannot run them yourself.
- Thousands of people share them, so the data changes underneath your tests.

Example: the site `qacloud.dev` looks great for practice, but it has no link to its source code, no mention of Docker, no named owner and no terms of use. If it is shut down tomorrow, a demo built on it stops working.

So we look for an application that is **open source** and can **run locally**. Then we make **our own copies** of everything it needs.

## 3. Choosing the application

Options considered:

| Application | UI | API | Why it was not chosen / note |
|---|---|---|---|
| qacloud.dev | ✅ | ✅ | No source code, cannot run locally |
| Practice Software Testing (Toolshop) | ✅ | ✅ (Swagger) | Excellent, but the license does not allow public hosting without the author's permission |
| Restful Booker Platform | ✅ | ✅ | Good for APIs and microservices, the UI is simpler |
| RealWorld (Conduit) | ✅ | ✅ | Good, but a "blog" app, less realistic for e-commerce |
| Sauce Demo (Swag Labs) | ✅ | ❌ | Frontend only, no backend or API |
| **PrestaShop** | ✅ | ✅ (Webservice) | **Chosen** |

**Why PrestaShop:**

- The site https://teststore.automationtesting.co.uk, popular for practice, is actually a plain PrestaShop installation. Locally we get practically the same store.
- It is **open source**, with a large community and a company behind it, and it has existed for more than 15 years.
- It has an official Docker image, so it starts with one command.
- **Realistic UI**: registration, login, search, filters, product variants, cart, multi-step checkout, admin panel. Great for showing good practices (stable locators, waits, Page Object Model).
- It has a **real database** (MySQL) and a built-in **Webservice API**, so UI, API and data can all be tested in the same application.

Version **8.2.9** was chosen because it has the "classic" theme, the same look as the teststore site.

## 4. Basic concepts before you continue

If you have not worked with Docker, this is enough to understand the rest:

- **Docker**: a tool that runs applications in isolated "boxes", without installing PHP, MySQL and the rest on your computer.
- **Image**: a ready-made, frozen box with everything already installed (Linux, Apache, PHP, PrestaShop). Like an installation disk.
- **Container**: a running image. Like a program that is running.
- **Volume**: where a container keeps its data (the database) so it does not disappear when the container stops.
- **Docker Compose**: a tool that reads one file (`docker-compose.yml`) and knows which containers to start and how to connect them. In our case two: the database and the store.
- **Registry**: an online "warehouse" for images. **Docker Hub** is the default public warehouse, and **GHCR** (GitHub Container Registry) is GitHub's, on our account.
- **Dockerfile**: instructions for building an image.
- **Fork**: a copy of someone else's GitHub repo on your account.
- **GitHub Release**: a place in a repo for large files that do not belong in git (zips, archives).
- **GitHub Actions**: GitHub's free temporary machines that run automated jobs (workflows) from the repo.

A more detailed table is in [HOW-IT-WORKS.md](HOW-IT-WORKS.md#basic-concepts), and short definitions are at the end of this document.

## 5. What we did and why, step by step

### Step 1: Forks of the PrestaShop repos

**What:** two forks were created on GitHub:
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): the PrestaShop source code (branch `8.2.x`)
- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): the Dockerfiles PrestaShop uses to build its Docker images

**Why:** when an original public repo is deleted, GitHub **does not delete public forks**. This way we always have the code.

**A limitation we discovered:** the forks alone are **not enough** to run the application. The Dockerfile in the fork downloads the PrestaShop zip from PrestaShop's server, and forks do not copy release files. If PrestaShop removes the zip, a build from the fork fails. That is why the next steps are needed too.

### Step 2: The main repo `prestashop-e2e`

**What:** a new repo of our own, [MareDz/prestashop-e2e](https://github.com/MareDz/prestashop-e2e). It holds `docker-compose.yml`, the "recipe" that says:
- which images to run (PrestaShop and MySQL)
- how to configure them (automatic install, admin account, language, country)
- which port the store is on (`localhost:8080`)
- where to keep the data (volumes)

**Why a new repo instead of changes in the fork:** the forks stay untouched, as faithful copies of the originals. Our repo is small and contains only what is **ours**: the setup, scripts, documentation, and later the tests.

**Why the source code is not merged into this repo:** it is not needed to run the application, because the application runs from a ready-made image. The source would only add hundreds of MB.

### Step 3: Pinned versions

**What:** `docker-compose.yml` contains an exact version (`8.2.9`, `8.0.46`), not `latest`.

**Why:** `latest` means "whatever the author published last". Today it is one version, in three months another, with different pages, and tests start failing without any change on our side. An example we saw on Docker Hub: PrestaShop tags like `9.2.x` and `nightly` are **rebuilt every day**. With a pinned version we get the same application everywhere, every time.

In the workflow the source images are pinned even more strictly, **by digest**, a unique fingerprint that cannot change.

### Step 4: Scripts for the database and backups

**What:** in `scripts/`:
- `db-snapshot.sh`: saves the database right after installation (clean state)
- `db-reset.sh`: restores the database to the clean state in a few seconds
- `save-images.sh`: saves the images as archives, for both computer architectures

**Why:** tests "dirty" the database (new customers, orders), and data in Docker survives a stop. Every test run should start from the same, known state.

### Step 5: Docker is not allowed on the work laptop

**What happened:** Docker Desktop was installed on the work laptop, but the device management system (IT) automatically removed it while it was running. Docker Desktop is free for personal use and small businesses, but companies with more than 250 employees or more than 10 million dollars in revenue need a paid license.

**Decision:** do not work around the company's rules. Instead, the images are built in **GitHub Actions**, and the application runs locally only on a machine where Docker is allowed. Free alternatives for local work are **Colima** and **Rancher Desktop**, after checking with IT.

### Step 6: A backup of the PrestaShop zip

**What:** the official `prestashop.zip` for version 8.2.9 (79 MB) was downloaded from PrestaShop's server and uploaded as the GitHub Release [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9) in our repo, with its SHA256 fingerprint:

```
fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d
```

**Why:** the Docker image is built from this zip (Step 1 explains that the forks do not have it). The SHA256 proves that the file is identical to the original. GitHub computed it on upload and the fingerprints match.

### Step 7: Our own Dockerfile in the repo

**What:** `docker/prestashop/` holds a complete Dockerfile with all its helper scripts, merged from two Dockerfiles in the `PrestaDocker` fork (the base PHP/Apache part and the PrestaShop 8.2.9 part). Differences from the original:
- the zip is downloaded from **our** Release, not from PrestaShop's server
- the build verifies the zip's SHA256, so it fails if the file was changed
- the PHP base image comes from our copy in GHCR

**Why:** now we can build the image **ourselves, with nothing from PrestaShop's side**.

### Step 8: GHCR and the `images` workflow

**What:** the workflow [`.github/workflows/images.yml`](../.github/workflows/images.yml) is started manually on GitHub and does 4 jobs:

1. **`mirror`**: copies the official images (MySQL, PHP, PrestaShop) to our GHCR
2. **`build`**: builds our PrestaShop image from `docker/prestashop/`, for amd64 and arm64
3. **`smoke`**: starts the store and checks that the store and admin work, then takes a clean database snapshot and commits it
4. **`archive`**: saves the images as `.tar.gz` in the Release [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9)

`docker-compose.yml` was switched to our GHCR images (`ghcr.io/maredz/...`), and the packages were made public, so anyone can pull them without logging in.

**Why GitHub Actions:** the images have to be built somewhere, and the work laptop has no Docker. GitHub Actions provides a free temporary machine with Docker.

**Why both amd64 and arm64:** Apple Silicon Macs are arm64, while GitHub Actions, servers and Windows/Intel machines are amd64. The image has to exist for both.

**A problem we ran into:** the first run failed in `mirror` with `403 Forbidden / denied`. The workflow created a new package in GHCR, but the package was not linked to the repo, so the workflow had no write access. Fix: the copies get the `org.opencontainers.image.source` annotation with a link to the repo, which GitHub uses to link the package to the repo. The empty package left over from the failed attempt was fixed by hand in the package settings. The second run passed completely.

### Step 9: Documentation

The README (day-to-day commands), [HOW-IT-WORKS.md](HOW-IT-WORKS.md) (technical reference), [NEXT_STEPS.md](../NEXT_STEPS.md) (state and plan, also for continuing in a new Claude Code session on another machine) and this guide. The whole repo is in English.

## 6. What the end result looks like

```
GitHub
├── MareDz/prestashop-e2e         ← main repo (you use this one)
│   ├── docker-compose.yml         recipe for running it
│   ├── docker/prestashop/         source of our image
│   ├── scripts/                   snapshot, reset, backup
│   ├── backup/clean-db.sql        clean database state
│   ├── .github/workflows/         the "images" workflow
│   ├── docs/                      documentation
│   └── Releases
│       ├── prestashop-8.2.9       PrestaShop zip (+ SHA256)
│       └── images-8.2.9           images as .tar.gz (amd64, arm64)
│
├── Packages (GHCR, public)
│   ├── ghcr.io/maredz/prestashop  8.2.9 (our build), 8.2.9-upstream (copy of the official one)
│   ├── ghcr.io/maredz/mysql       8.0.46
│   └── ghcr.io/maredz/php         8.1-apache-bookworm
│
├── MareDz/PrestaDocker            ← fork, backup
└── MareDz/PrestaShopSource        ← fork, backup
```

**What this means in practice:** the application is under our control in several independent places. If PrestaShop deletes its images, zip and repos, nothing changes on our side.

| If this disappears... | We use |
|---|---|
| The image on Docker Hub | Our copies in GHCR (already in use) |
| The PrestaShop zip or repos | Our Release and our Dockerfile |
| Our GHCR | The `.tar.gz` from the Release `images-8.2.9` |
| Both GHCR and the Release | A build from `docker/prestashop/` |
| Your laptop | Everything is on GitHub |

Commands for each scenario are in [HOW-IT-WORKS.md](HOW-IT-WORKS.md#scenarios).

**Important to understand:** GitHub Actions **builds and stores** the images, but it **does not host** the store. You only see the store on the machine where you run it.

## 7. Guide: running it from scratch

Assumption: a machine where you are allowed to have Docker. On a work computer, check with IT first.

### 7.1 Install Docker

Pick one option:

| Option | Who it suits | Install (macOS with Homebrew) |
|---|---|---|
| Docker Desktop | Personal computer, or a company with a license | `brew install --cask docker-desktop`, then open Docker from Applications and accept the terms |
| Colima | Free, no graphical interface | `brew install colima docker docker-compose`, then `colima start --cpu 4 --memory 6` |
| Rancher Desktop | Free, with a graphical interface | From https://rancherdesktop.io |

On Windows and Linux: Docker Desktop or Rancher Desktop from their websites.

Check:

```bash
docker compose version
```

It should print a version, e.g. `Docker Compose version v5.x`.

### 7.2 Get the repo

You need `git` (on a Mac it comes with the Xcode Command Line Tools).

```bash
git clone https://github.com/MareDz/prestashop-e2e.git
cd prestashop-e2e
```

### 7.3 Start the store

```bash
docker compose up -d
```

The first time, Docker downloads the images (about 1 GB) and installs PrestaShop into the database, so it takes a few minutes. Progress:

```bash
docker compose logs -f prestashop
```

Leave the logs with `Ctrl+C`; the store keeps running.

Check that both containers are running (status `Up`):

```bash
docker compose ps
```

### 7.4 Open it in the browser

| | URL |
|---|---|
| Store | http://localhost:8080 |
| Admin panel | http://localhost:8080/admin-dev |

Admin account (local only): `demo@example.com` / `demo_admin_123`.

### 7.5 Restore the database to the clean state

Before every test run, or whenever you want a fresh store:

```bash
./scripts/db-reset.sh
```

### 7.6 Stop it

```bash
docker compose down
```

The data is kept. The next `docker compose up -d` takes a few seconds.

Start over completely (deletes the database, the next start does a fresh install):

```bash
docker compose down -v
```

If you use Colima, stop it at the end too: `colima stop`.

## 8. When something does not work

| Symptom | Cause and fix |
|---|---|
| `command not found: docker` | Docker is not installed or not running. Open Docker Desktop / Rancher, or run `colima start`. |
| `Cannot connect to the Docker daemon` | The Docker app is not running. Start it and wait until it says "Engine running". |
| `localhost:8080` does not open right after `up -d` | The install is still running. Follow `docker compose logs -f prestashop`. |
| `port is already allocated` | Something else uses port 8080. In `docker-compose.yml` change `"8080:80"` and `PS_DOMAIN` to another port, then `docker compose down -v` and `up -d`. |
| `denied` or `unauthorized` when pulling images | The GHCR packages are not public. Make them public, or run `docker login ghcr.io -u MareDz` with a token that has `read:packages`. |
| The store works, but the data is "weird" from old tests | `./scripts/db-reset.sh` |
| Everything is broken and you do not know why | `docker compose down -v`, then `docker compose up -d` (fresh install) |
| The `images` workflow failed | Open the run on GitHub, expand the red step and read the last lines of the log. For `403 denied` see [HOW-IT-WORKS.md](HOW-IT-WORKS.md#packages-must-be-public). |

## 9. What comes next

The environment is done. The next step is the demo itself, in this same repo:

- **pytest** as the foundation, with `ui` and `api` markers to run them separately
- **Playwright** for UI tests, with the Page Object Model (home, product, cart, checkout)
- **httpx** or **requests** for the API (PrestaShop Webservice), and **pydantic** to validate responses
- **Allure** for reports
- A **GitHub Actions** workflow that starts the store, restores the clean database, runs the tests and publishes the report
- A hybrid scenario: data created through the API, then verified in the UI

## 10. Glossary

| Term | Explanation |
|---|---|
| amd64 / arm64 | Processor architectures. arm64: Apple Silicon Macs. amd64: Intel/AMD, servers, GitHub Actions. |
| Container | A running image. |
| Digest | A unique fingerprint of an image (`sha256:...`) that cannot change. |
| Docker Compose | Runs several connected containers from one file. |
| Docker Hub | The default public registry (`docker.io`). |
| Dockerfile | Instructions for building an image. |
| Fork | A copy of someone else's repo on your GitHub account. |
| GHCR | GitHub Container Registry (`ghcr.io`), a registry on your GitHub account. |
| GitHub Actions | Automated jobs (workflows) on GitHub's temporary machines. |
| Image | A ready-made, immutable "box" with the application and everything it needs. |
| Release | A place in a GitHub repo for large files. |
| SHA256 | A file's fingerprint. If the file changes by even one byte, the fingerprint is completely different. |
| Smoke test | A quick check that the application works at all. |
| Database snapshot | The saved state of the database at one moment, here right after installation. |
| Tag | A version name of an image, e.g. `8.2.9`. |
| Volume | Persistent storage for a container's data. |
| Workflow | A series of automated steps in GitHub Actions, defined in `.github/workflows/`. |
