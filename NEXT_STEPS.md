# Next steps

Handoff for continuing the work. If you are a Claude Code session reading this: this is the current state and plan, continue from "What is left".

How the whole setup works: [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## Project goal

A Python UI and API test automation demo against a PrestaShop store.
The application must be fully under our control: it has to keep working even if PrestaShop removes its images, zip or repos.

## What is done

- `docker-compose.yml` with pinned versions (PrestaShop `8.2.9`, MySQL `8.0.46`), using our GHCR images.
- `docker/prestashop/`: the full build context of the PrestaShop image (merged from the fork `MareDz/PrestaDocker`), with the zip from our release and a SHA256 check. `docker compose build prestashop` builds the image with nothing fetched from PrestaShop's side.
- The workflow `.github/workflows/images.yml` does what previously had to be done by hand on a machine with Docker: image copies in GHCR, a build from source (amd64 + arm64), a check that the store and admin work, a clean database snapshot, and `.tar.gz` copies in the Release `images-8.2.9`.
- Forks as a code backup: [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker), [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource) (branch `8.2.x`).
- Zip backup: Release [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9), SHA256 `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`.

## Key decisions

- Versions are pinned on purpose. The sources of the GHCR copies are also pinned by digest (in the workflow).
- PrestaShop 8.2 was chosen because it has the "classic" theme, the same look as https://teststore.automationtesting.co.uk.
- Docker Desktop is not allowed on the work laptop. That is why the images are built in GitHub Actions. For running locally: Colima or Rancher Desktop, after checking with IT.
- Test plan: pytest, Playwright (UI, Page Object Model), httpx/requests and pydantic (API), Allure reports, GitHub Actions.
- Tests go into this same repo (`tests/ui`, `tests/api`).
- The whole repo is in English.

## What is left

- [x] **`images` workflow** passed on 2026-12-22 (run [51017513023](https://github.com/MareDz/prestashop-e2e/actions/runs/51017513023)), all jobs green, both smoke tests (`8.2.9` and `8.2.9-upstream`) confirmed that the store and admin work.
- [x] **Packages are public**: `ghcr.io/maredz/prestashop` (`8.2.9`, `8.2.9-upstream`), `ghcr.io/maredz/mysql:8.0.46` and `ghcr.io/maredz/php:8.1-apache-bookworm` can be pulled without logging in.
- [x] **`backup/clean-db.sql`** is committed (by the workflow), and the Release [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9) has `images-amd64.tar.gz` and `images-arm64.tar.gz`.
- [ ] **Locally** (once Docker is available): `docker compose up -d`, then open http://localhost:8080 and http://localhost:8080/admin-dev.
- [ ] **Tests.** A pytest project skeleton: Playwright with POM pages (home, product, cart, checkout), API tests, and a GitHub Actions workflow that starts the environment and runs the tests.

When a step is done, tick it here, or delete this file once everything is finished.
