# prestashop-e2e

A ready-to-run PrestaShop store for test automation demos.

This repo only **starts the application**. The tests live in separate demo repos, which use this one as their environment. It pins the exact application version, and it keeps its own copies of everything the store needs, so it keeps working even if PrestaShop removes its images or downloads.

| Component | Version |
|---|---|
| PrestaShop | `ghcr.io/maredz/prestashop:8.2.9` (classic theme), built by us from `docker/prestashop/` |
| MySQL | `ghcr.io/maredz/mysql:8.0.46` (copy of the official `mysql:8.0.46`) |

Versions are pinned on purpose. Change them only deliberately, because a new version can change how pages look and break the tests in the demo repos.

## Documentation

- [docs/GUIDE.md](docs/GUIDE.md): new here? The goal, what was done and why.
- [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md): reference. Images, the workflow, backups and recovery, using this from a demo repo, troubleshooting.

## Quick start

You need Docker with the `docker compose` command: [Docker Desktop](https://www.docker.com/products/docker-desktop/) (larger companies need a paid license), [Colima](https://github.com/abiosoft/colima) or [Rancher Desktop](https://rancherdesktop.io/) (both free). On a work computer, check what is allowed first.

```bash
git clone https://github.com/MareDz/prestashop-e2e.git
cd prestashop-e2e
docker compose up -d
```

The first start downloads the images and installs PrestaShop, which takes a few minutes. Follow it with `docker compose logs -f prestashop` (leave with `Ctrl+C`). Later starts take a few seconds.

| | URL |
|---|---|
| Store | http://localhost:8080 |
| Admin | http://localhost:8080/admin-dev |

Admin account (local only): `demo@example.com` / `demo_admin_123`.

## Stopping

| What you want | Command | Data |
|---|---|---|
| Stop the application | `docker compose down` | Kept |
| Just pause the containers | `docker compose stop` (resume: `docker compose start`) | Kept |
| Delete everything and start over | `docker compose down -v` | **Deleted**, the next `up -d` does a fresh install |

With Colima, stop Docker itself when you are done: `colima stop`.

## Clean database

Restore the store to the state right after installation (from `backup/clean-db.sql`). Run it before each test run:

```bash
./scripts/db-reset.sh
```

## Using it from a demo repo

Locally: start the store here with `docker compose up -d`, then run the demo's tests against `http://localhost:8080`.

In a demo repo's GitHub Actions workflow: check out this repo, start it and reset the database before the tests. The snippet is in [HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md#using-this-environment-from-a-demo-repo).

## Status

- [x] Environment with pinned versions, our own image build and backups (GHCR, Releases, source)
- [x] `images` workflow passed, packages public, clean database snapshot committed
- [x] Recovery from source verified on 2026-12-22: image built locally from `docker/prestashop/` with `api.prestashop-project.org` blocked, zip SHA256 `OK`, store `200`, admin login works ([how](docs/HOW-IT-WORKS.md#scenarios))
- [x] Local run from the GHCR images verified on 2026-12-22 (macOS arm64, Colima): no login needed, store `200`, admin login works, `db-reset.sh` works
- [x] Recovery from `images-arm64.tar.gz` verified on 2026-12-22 (single-platform archive from run 51102716089): SHA256 matches, only `linux/arm64` inside, `docker load`, started with `--pull never`, store `200`, admin login works, `db-reset.sh` works
- [x] Re-running the `images` workflow keeps the verified image: `ghcr.io/maredz/prestashop:8.2.9` digest unchanged (`sha256:0ecfee84…cc46`)
- [ ] Recovery from `images-amd64.tar.gz` on an amd64 machine (not tested yet)
