# Next steps

Handoff za nastavak rada na drugom računaru (onom gde je Docker dozvoljen).
Ako si Claude Code sesija koja ovo čita: ovo je stanje i plan, nastavi od "Šta je ostalo".

## Cilj projekta

Demo UI i API test automatizacije u Pythonu nad PrestaShop prodavnicom.
Aplikacija mora da bude potpuno pod našom kontrolom: da radi i ako PrestaShop ukloni image-e, zip ili repoe.

## Šta je urađeno

- **Ovaj repo (`MareDz/prestashop-e2e`)**: `docker-compose.yml` sa zaključanim verzijama (PrestaShop `8.2.9`, MySQL `8.0.46`), skripte u `scripts/` i README sa uputstvom za pokretanje i gašenje.
- **Forkovi kao rezerva koda:**
  - [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): fork `PrestaShop/docker`. Dockerfile za našu verziju je u `images/8.2.9/8.1-apache/Dockerfile`.
  - [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): fork `PrestaShop/PrestaShop` (grana `8.2.x`).
- **Rezervna kopija PrestaShop zipa**: GitHub Release [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9) u ovom repou. SHA256 `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`, proveren i poklapa se sa originalom.

## Važne odluke

- Verzije su zaključane namerno. Menjati ih samo svesno.
- PrestaShop 8.2 je izabran jer ima "classic" temu, isti izgled kao https://teststore.automationtesting.co.uk.
- Na službenom laptopu Docker Desktop nije dozvoljen (sistem za upravljanje računarom ga je automatski obrisao). Zato se Docker deo radi na drugom računaru. Alternative: Colima ili Rancher Desktop, uz proveru sa IT-om.
- Plan za testove: pytest, Playwright (UI, Page Object Model), httpx/requests i pydantic (API), Allure izveštaji, GitHub Actions.
- Testovi idu u ovaj isti repo (`tests/ui`, `tests/api`). Ako kasnije bude više različitih demoa, testovi se izdvajaju u posebne repoe, a ovaj ostaje okruženje.

## Šta je ostalo

Na računaru sa Docker-om, iz foldera ovog repoa:

1. **Prvo pokretanje i provera**
   ```bash
   docker compose up -d
   docker compose logs -f prestashop
   ```
   Kad se instalacija završi, proveri http://localhost:8080 i http://localhost:8080/admin-dev.
   Aplikacija nikad nije podignuta do kraja, pa ovo je prva prava provera setupa.

2. **Snapshot čiste baze**, odmah posle prve instalacije:
   ```bash
   ./scripts/db-snapshot.sh
   ```
   Commituj `backup/clean-db.sql`.

3. **Rezervna kopija Docker image-a na disku:**
   ```bash
   ./scripts/save-images.sh
   ```
   Pravi `backup/images-amd64.tar` i `backup/images-arm64.tar`. Ne idu u git, sačuvaj ih na eksternom disku ili u cloud-u.

4. **Kopija image-a u GHCR** (glavna zaštita, i za CI):
   - Napravi GitHub token (classic) sa dozvolom `write:packages`. Ne lepi ga u chat.
   - ```bash
     docker login ghcr.io -u MareDz
     docker buildx imagetools create -t ghcr.io/maredz/prestashop:8.2.9 prestashop/prestashop:8.2.9
     docker buildx imagetools create -t ghcr.io/maredz/mysql:8.0.46 mysql:8.0.46
     ```
   - U `docker-compose.yml` promeni `image:` linije na `ghcr.io/maredz/prestashop:8.2.9` i `ghcr.io/maredz/mysql:8.0.46`.
   - Proveri da su paketi javni (GitHub → Packages → paket → Package settings), da CI i drugi računari mogu da ih povuku bez logina.
   - Ponovo `docker compose up -d` da potvrdiš da radi sa GHCR image-ima, pa commit i push.

5. **Posle toga: testovi.** Kostur pytest projekta: Playwright sa POM stranicama (početna, proizvod, korpa, checkout), API testovi i GitHub Actions workflow koji diže okruženje i pokreće testove.

Kad je neki korak gotov, označi ga ovde ili obriši ovaj fajl kad sve bude završeno.
