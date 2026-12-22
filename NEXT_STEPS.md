# Next steps

Handoff za nastavak rada. Ako si Claude Code sesija koja ovo čita: ovo je stanje i plan, nastavi od "Šta je ostalo".

Kako ceo setup radi: [docs/KAKO-RADI.md](docs/KAKO-RADI.md).

## Cilj projekta

Demo UI i API test automatizacije u Pythonu nad PrestaShop prodavnicom.
Aplikacija mora da bude potpuno pod našom kontrolom: da radi i ako PrestaShop ukloni image-e, zip ili repoe.

## Šta je urađeno

- `docker-compose.yml` sa zaključanim verzijama (PrestaShop `8.2.9`, MySQL `8.0.46`), koristi naše GHCR image-e.
- `docker/prestashop/`: ceo build kontekst PrestaShop image-a (spojen iz forka `MareDz/PrestaDocker`), zip iz našeg release-a sa SHA256 proverom. `docker compose build prestashop` pravi image bez ičega sa PrestaShop strane.
- Workflow `.github/workflows/images.yml` radi ono što je ranije trebalo ručno na računaru sa Docker-om: kopije image-a u GHCR, build iz izvora (amd64 + arm64), proveru da prodavnica i admin rade, snapshot čiste baze i `.tar.gz` kopije u Release `images-8.2.9`.
- Forkovi kao rezerva koda: [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker), [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource) (grana `8.2.x`).
- Rezervna kopija zipa: Release [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9), SHA256 `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`.

## Važne odluke

- Verzije su zaključane namerno. Izvori za GHCR kopije su zaključani i po digest-u (u workflow-u).
- PrestaShop 8.2 je izabran jer ima "classic" temu, isti izgled kao https://teststore.automationtesting.co.uk.
- Na službenom laptopu Docker Desktop nije dozvoljen. Zato se image-i prave u GitHub Actions. Za lokalno pokretanje: Colima ili Rancher Desktop, uz proveru sa IT-om.
- Plan za testove: pytest, Playwright (UI, Page Object Model), httpx/requests i pydantic (API), Allure izveštaji, GitHub Actions.
- Testovi idu u ovaj isti repo (`tests/ui`, `tests/api`).

## Šta je ostalo

- [x] **Workflow `images`** prošao 2026-12-22 (run [51017513023](https://github.com/MareDz/prestashop-e2e/actions/runs/51017513023)), sva 4 joba zelena, oba smoke testa (`8.2.9` i `8.2.9-upstream`) potvrdila da prodavnica i admin rade.
- [x] **Paketi su javni**: `ghcr.io/maredz/prestashop` (`8.2.9`, `8.2.9-upstream`), `ghcr.io/maredz/mysql:8.0.46`, `ghcr.io/maredz/php:8.1-apache-bookworm` se povlače bez logina.
- [x] **`backup/clean-db.sql`** je commitovan (workflow), i Release [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9) ima `images-amd64.tar.gz` i `images-arm64.tar.gz`.
- [ ] **Lokalno** (kad postoji Docker): `docker compose up -d`, otvoriti http://localhost:8080 i http://localhost:8080/admin-dev.
- [ ] **Testovi.** Kostur pytest projekta: Playwright sa POM stranicama (početna, proizvod, korpa, checkout), API testovi i GitHub Actions workflow koji diže okruženje i pokreće testove.

Kad je neki korak gotov, označi ga ovde ili obriši ovaj fajl kad sve bude završeno.
