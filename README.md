# prestashop-e2e

A local PrestaShop store for demoing UI and API test automation.
This repo is the single place every demo project relies on: it defines the exact application version and how to start it.

| Component | Version |
|---|---|
| PrestaShop | `ghcr.io/maredz/prestashop:8.2.9` (classic theme), built by us from `docker/prestashop/` |
| MySQL | `ghcr.io/maredz/mysql:8.0.46` (copy of the official `mysql:8.0.46`) |

Versions are pinned on purpose. Change them only deliberately, because a new version can change how pages look and break the tests.

**New here?** Start with [docs/GUIDE.md](docs/GUIDE.md): the project's goal, what was done and why, and how to run it from scratch.

**How it all works** (images, GHCR, the workflow, local builds, backups, what if something disappears): [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## Prerequisites

Docker with the `docker compose` command. Any of these works the same way:

- [Docker Desktop](https://www.docker.com/products/docker-desktop/): free for personal use and small businesses, larger companies need a paid license
- [Colima](https://github.com/abiosoft/colima): free and open source, no graphical interface
- [Rancher Desktop](https://rancherdesktop.io/): free and open source, with a graphical interface

On a work computer, check what is allowed first.

Check that Docker is ready:

```bash
docker compose version
```

## Starting

1. Start Docker (open Docker Desktop or Rancher Desktop, or run `colima start` for Colima).
2. Go to the repo folder and start the application:

   ```bash
   cd prestashop-e2e
   docker compose up -d
   ```

   The images are pulled from GHCR. If the packages are not public, run `docker login ghcr.io -u MareDz` first (GitHub token with `read:packages`). If the pull fails, Compose builds the PrestaShop image from `docker/prestashop/` itself.

3. The first start downloads the images and installs PrestaShop, so it takes a few minutes. Follow the progress with:

   ```bash
   docker compose logs -f prestashop
   ```

   Leave the logs with `Ctrl+C`; the application keeps running. Every later start takes a few seconds.

4. Check that both containers (`db` and `prestashop`) are `Up`:

   ```bash
   docker compose ps
   ```

5. Open in the browser:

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

Quitting Docker or restarting the computer also stops the application, and the data is kept. Start it again with `docker compose up -d`.

With Colima, stop Docker itself when you are done: `colima stop`.

## Clean database state

`backup/clean-db.sql` is the database state right after installation. The `images` workflow creates and commits it if it does not exist yet. Manually, after the first install: `./scripts/db-snapshot.sh`.

Before each test run:

```bash
./scripts/db-reset.sh
```

## Where the images come from

Everything the environment needs is stored on our side, in three places. The [`images`](.github/workflows/images.yml) workflow (GitHub → Actions → images → Run workflow) creates all of it, without a local Docker:

1. **GHCR** (the main place, used by `docker-compose.yml` and CI):
   - `ghcr.io/maredz/prestashop:8.2.9`: built from `docker/prestashop/` in this repo
   - `ghcr.io/maredz/prestashop:8.2.9-upstream`: copy of the official `prestashop/prestashop:8.2.9`
   - `ghcr.io/maredz/mysql:8.0.46` and `ghcr.io/maredz/php:8.1-apache-bookworm`: copies of the official images
2. **GitHub Release [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9)**: `images-amd64.tar.gz` and `images-arm64.tar.gz`. If GHCR disappears too:

   ```bash
   gunzip -c images-arm64.tar.gz | docker load   # Apple Silicon; amd64 for Intel, Windows and CI
   ```

3. **Source in this repo**: `docker/prestashop/Dockerfile` with all its scripts. The PrestaShop zip is downloaded from the release below and its SHA256 is verified. Build from source:

   ```bash
   docker compose build prestashop
   ```

   The build only needs the PHP base image (`ghcr.io/maredz/php:8.1-apache-bookworm`) and Debian packages. If the GHCR copy of the PHP image is not available either: `docker compose build --build-arg PHP_IMAGE=php:8.1-apache-bookworm prestashop`.

After starting the environment, the workflow checks that the store and admin work, and only then creates the `.tar.gz` copies.

The workflow **does not host** the application: it starts the store on a temporary GitHub machine only to check it, then deletes the machine. You only see the application where you run `docker compose up -d`. Details: [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md#the-images-workflow).

## Backup of the PrestaShop zip

A copy of the official zip is stored as a GitHub Release in this repo, and the image is built from it:

- Release: [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9)
- SHA256: `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`

## Related repos (backup)

- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): fork of `PrestaShop/docker` (Dockerfiles; `docker/prestashop/` was merged from commit `5351c05`)
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): fork of `PrestaShop/PrestaShop` (source code, branch `8.2.x`)

## Status

- [x] Environment with pinned versions, our own image build and backups (GHCR, Releases, source)
- [x] `images` workflow passed, packages public, clean database snapshot committed
- [ ] Run the store locally on a machine with Docker and open the store and admin
- [ ] Test automation: pytest, Playwright (UI, Page Object Model), API tests, Allure, GitHub Actions (plan in [docs/GUIDE.md](docs/GUIDE.md#9-what-comes-next))
