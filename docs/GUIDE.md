# Guide: why this environment exists and how it was built

This document is for someone seeing the project **for the first time**. It explains the goal, what was done and **why** it was done this way.

- To run the store: [README](../README.md)
- For technical details, recovery scenarios and troubleshooting: [HOW-IT-WORKS.md](HOW-IT-WORKS.md)

If you have not worked with Docker before, read [Basic concepts](HOW-IT-WORKS.md#basic-concepts) first. It takes two minutes and makes the rest easier to follow.

---

## Contents

1. [Goal](#1-goal)
2. [The problem we are solving](#2-the-problem-we-are-solving)
3. [Choosing the application](#3-choosing-the-application)
4. [What we did and why, step by step](#4-what-we-did-and-why-step-by-step)
5. [What the end result looks like](#5-what-the-end-result-looks-like)
6. [How the demos use it](#6-how-the-demos-use-it)

---

## 1. Goal

Build **Python test automation demos**, with UI and API tests, against a realistic web store.

The main requirement: **the application under test must be fully under our control.** The demos have to keep working a year from now, no matter what the application's authors do.

This repo is the first half of that: a stable environment that starts the store. The tests themselves live in separate demo repos (see [section 6](#6-how-the-demos-use-it)).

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

## 4. What we did and why, step by step

### Step 1: Forks of the PrestaShop repos

**What:** two forks were created on GitHub:
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): the PrestaShop source code (branch `8.2.x`)
- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): the Dockerfiles PrestaShop uses to build its Docker images

**Why:** when an original public repo is deleted, GitHub **does not delete public forks**. This way we always have the code.

**A limitation we discovered:** the forks alone are **not enough** to run the application. The Dockerfile in the fork downloads the PrestaShop zip from PrestaShop's server, and forks do not copy release files. If PrestaShop removes the zip, a build from the fork fails. That is why the next steps are needed too.

### Step 2: This repo, `prestashop-e2e`

**What:** a new repo of our own, [MareDz/prestashop-e2e](https://github.com/MareDz/prestashop-e2e). It holds `docker-compose.yml`, the "recipe" that says which images to run (PrestaShop and MySQL), how to configure them (automatic install, admin account, language, country), which port the store is on (`localhost:8080`) and where to keep the data.

**Why a new repo instead of changes in the fork:** the forks stay untouched, as faithful copies of the originals. This repo is small and contains only what is **ours**: the setup, scripts and documentation.

**Why the source code is not merged into this repo:** it is not needed to run the application, because the application runs from a ready-made image. The source would only add hundreds of MB.

**Why no tests in this repo:** several different demos will use the same store. Keeping the environment separate means each demo can have its own tools and structure, while all of them rely on one stable store.

### Step 3: Pinned versions

**What:** `docker-compose.yml` contains an exact version (`8.2.9`, `8.0.46`), not `latest`.

**Why:** `latest` means "whatever the author published last". Today it is one version, in three months another, with different pages, and tests start failing without any change on our side. An example we saw on Docker Hub: PrestaShop tags like `9.2.x` and `nightly` are **rebuilt every day**. With a pinned version we get the same application everywhere, every time.

In the workflow the source images are pinned even more strictly, **by digest**, a unique fingerprint that cannot change.

### Step 4: Scripts for the database and backups

**What:** in `scripts/`, a database snapshot (`db-snapshot.sh`), a reset to that snapshot (`db-reset.sh`), and saving the images as archives (`save-images.sh`).

**Why:** tests "dirty" the database (new customers, orders), and data in Docker survives a stop. Every test run should start from the same, known state, and resetting takes seconds instead of a fresh install.

### Step 5: Docker is not allowed on the work laptop

**What happened:** Docker Desktop was installed on the work laptop, but the device management system (IT) automatically removed it while it was running. Docker Desktop is free for personal use and small businesses, but companies with more than 250 employees or more than 10 million dollars in revenue need a paid license.

**Decision:** do not work around the company's rules. Instead, the images are built in **GitHub Actions**, and the store runs locally only on a machine where Docker is allowed. Free alternatives for local work are **Colima** and **Rancher Desktop**, after checking with IT.

### Step 6: A backup of the PrestaShop zip

**What:** the official `prestashop.zip` for version 8.2.9 (79 MB) was downloaded from PrestaShop's server and uploaded as the GitHub Release [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9), with its SHA256 fingerprint `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`.

**Why:** the Docker image is built from this zip, and the forks do not have it (Step 1). The SHA256 proves that the file is identical to the original. GitHub computed it on upload and the fingerprints match.

### Step 7: Our own Dockerfile in the repo

**What:** `docker/prestashop/` holds a complete Dockerfile with all its helper scripts, merged from two Dockerfiles in the `PrestaDocker` fork. It downloads the zip from **our** Release and verifies its SHA256.

**Why:** now we can build the image **ourselves, with nothing from PrestaShop's side**.

### Step 8: GHCR and the `images` workflow

**What:** the workflow [`.github/workflows/images.yml`](../.github/workflows/images.yml), started manually on GitHub, copies the official images to our GHCR, builds our PrestaShop image for amd64 and arm64, checks that the store and admin work, commits the clean database snapshot, and saves the images as `.tar.gz` in a Release. `docker-compose.yml` uses our GHCR images, and the packages are public. The jobs are described in [HOW-IT-WORKS.md](HOW-IT-WORKS.md#the-images-workflow).

**Why GitHub Actions:** the images have to be built somewhere, and the work laptop has no Docker. GitHub Actions provides a free temporary machine with Docker.

**Why both amd64 and arm64:** Apple Silicon Macs are arm64, while GitHub Actions, servers and Windows/Intel machines are amd64. The image has to exist for both.

**A problem we ran into:** the first run failed with `403 Forbidden / denied`. The workflow created a new GHCR package that was not linked to the repo, so it had no write access. Fix: the copies get the `org.opencontainers.image.source` annotation, which GitHub uses to link the package to the repo. The empty package left over from the failed attempt was fixed by hand in the package settings. The second run passed completely.

### Step 9: Documentation

The [README](../README.md) (how to run it), [HOW-IT-WORKS.md](HOW-IT-WORKS.md) (technical reference) and this guide. Each topic is described in one place, and the whole repo is in English.

## 5. What the end result looks like

```
GitHub
├── MareDz/prestashop-e2e         ← this repo: starts the store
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
├── Demo repos (separate)          ← the tests, using this environment
├── MareDz/PrestaDocker            ← fork, backup
└── MareDz/PrestaShopSource        ← fork, backup
```

**What this means in practice:** the store is under our control in several independent places. If PrestaShop deletes its images, zip and repos, nothing changes on our side.

| If this disappears... | We use |
|---|---|
| The image on Docker Hub | Our copies in GHCR (already in use) |
| The PrestaShop zip or repos | Our Release and our Dockerfile |
| Our GHCR | The `.tar.gz` from the Release `images-8.2.9` |
| Both GHCR and the Release | A build from `docker/prestashop/` |
| Your laptop | Everything is on GitHub |

Commands for each scenario are in [HOW-IT-WORKS.md](HOW-IT-WORKS.md#scenarios).

**Important to understand:** GitHub Actions **builds and stores** the images, but it **does not host** the store. You only see the store on the machine where you run it.

## 6. How the demos use it

Each demo is its own repo with its own test code. A demo:

1. starts the store from this repo (locally with `docker compose up -d`, or in its CI by checking out this repo),
2. resets the database with `./scripts/db-reset.sh`,
3. runs its tests against `http://localhost:8080`.

The CI snippet and the advice to pin this repo's version are in [HOW-IT-WORKS.md](HOW-IT-WORKS.md#using-this-environment-from-a-demo-repo).

The first planned demo: pytest, Playwright for UI tests with the Page Object Model, httpx or requests with pydantic for the PrestaShop Webservice API, Allure reports, and GitHub Actions. For the API tests the Webservice has to be enabled once in the admin panel (Advanced Parameters → Webservice) and an API key created.
