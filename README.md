# prestashop-e2e

Lokalno okruženje sa PrestaShop prodavnicom za demo UI i API testova.
Ovaj repo je jedino mesto na koje se oslanjaju svi demo projekti: definiše tačnu verziju aplikacije i kako se podiže.

| Komponenta | Verzija |
|---|---|
| PrestaShop | `ghcr.io/maredz/prestashop:8.2.9` (classic tema), pravimo ga sami iz `docker/prestashop/` |
| MySQL | `ghcr.io/maredz/mysql:8.0.46` (kopija zvaničnog `mysql:8.0.46`) |

Verzije su zaključane namerno. Menjaj ih samo svesno, jer promena verzije može da promeni izgled stranica i polomi testove.

**Prvi put ovde?** Počni od [docs/VODIC.md](docs/VODIC.md): cilj projekta, šta je urađeno i zašto, i pokretanje od nule.

**Kako sve ovo radi** (image-i, GHCR, workflow, lokalni build, rezerve, šta ako nešto nestane): [docs/KAKO-RADI.md](docs/KAKO-RADI.md).

## Preduslovi

Docker sa `docker compose` komandom. Bilo koja od ovih varijanti radi isto:

- [Docker Desktop](https://www.docker.com/products/docker-desktop/): besplatan za ličnu upotrebu i male firme, a za veće firme traži licencu
- [Colima](https://github.com/abiosoft/colima): besplatan i open source, bez grafičkog interfejsa
- [Rancher Desktop](https://rancherdesktop.io/): besplatan i open source, sa grafičkim interfejsom

Na službenom računaru prvo proveri šta je dozvoljeno.

Provera da je Docker spreman:

```bash
docker compose version
```

## Pokretanje

1. Pokreni Docker (otvori Docker Desktop ili Rancher Desktop, ili `colima start` za Colima).
2. Uđi u folder repoa i podigni aplikaciju:

   ```bash
   cd prestashop-e2e
   docker compose up -d
   ```

   Image-i se povlače iz GHCR-a. Ako paketi nisu javni, prvo `docker login ghcr.io -u MareDz` (GitHub token sa `read:packages`). Ako povlačenje ne uspe, Compose sam napravi PrestaShop image iz `docker/prestashop/`.

3. Prvo pokretanje skida image-e i instalira PrestaShop, pa traje nekoliko minuta. Napredak pratiš sa:

   ```bash
   docker compose logs -f prestashop
   ```

   Iz logova izlaziš sa `Ctrl+C`, a aplikacija nastavlja da radi. Svako sledeće pokretanje traje nekoliko sekundi.

4. Proveri da oba kontejnera (`db` i `prestashop`) imaju status `Up`:

   ```bash
   docker compose ps
   ```

5. Otvori u browseru:

   | | URL |
   |---|---|
   | Prodavnica | http://localhost:8080 |
   | Admin | http://localhost:8080/admin-dev |

   Admin nalog (samo za lokal): `demo@example.com` / `demo_admin_123`.

## Gašenje

| Šta hoćeš | Komanda | Podaci |
|---|---|---|
| Ugasi aplikaciju | `docker compose down` | Ostaju |
| Samo pauziraj kontejnere | `docker compose stop` (nastavak: `docker compose start`) | Ostaju |
| Obriši sve i kreni od nule | `docker compose down -v` | **Brišu se**, sledeći `up -d` radi novu instalaciju |

Gašenje Docker-a ili restart računara takođe zaustavlja aplikaciju, a podaci ostaju. Posle toga je ponovo podigneš sa `docker compose up -d`.

Za Colima, kad završiš, ugasi i sam Docker: `colima stop`.

## Čisto stanje baze

`backup/clean-db.sql` je stanje baze odmah posle instalacije. Workflow `images` ga pravi i commituje sam, ako još ne postoji. Ručno, posle prve instalacije: `./scripts/db-snapshot.sh`.

Pre svakog test runa:

```bash
./scripts/db-reset.sh
```

## Odakle dolaze image-i

Sve što okruženju treba čuva se kod nas, na tri mesta. Workflow [`images`](.github/workflows/images.yml) (GitHub → Actions → images → Run workflow) pravi sve, bez lokalnog Docker-a:

1. **GHCR** (glavno mesto, koriste ga `docker-compose.yml` i CI):
   - `ghcr.io/maredz/prestashop:8.2.9`: napravljen iz `docker/prestashop/` u ovom repou
   - `ghcr.io/maredz/prestashop:8.2.9-upstream`: kopija zvaničnog `prestashop/prestashop:8.2.9`
   - `ghcr.io/maredz/mysql:8.0.46` i `ghcr.io/maredz/php:8.1-apache-bookworm`: kopije zvaničnih image-a
2. **GitHub Release [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9)**: `images-amd64.tar.gz` i `images-arm64.tar.gz`. Ako i GHCR nestane:

   ```bash
   gunzip -c images-arm64.tar.gz | docker load   # Apple Silicon; amd64 za Intel, Windows i CI
   ```

3. **Izvor u ovom repou**: `docker/prestashop/Dockerfile` sa svim skriptama. PrestaShop zip se skida iz release-a ispod i proverava SHA256. Build iz izvora:

   ```bash
   docker compose build prestashop
   ```

   Build traži samo PHP base image (`ghcr.io/maredz/php:8.1-apache-bookworm`) i Debian pakete. Ako ni GHCR kopija PHP image-a nije dostupna: `docker compose build --build-arg PHP_IMAGE=php:8.1-apache-bookworm prestashop`.

Workflow posle podizanja proverava da prodavnica i admin rade, pa tek onda pravi `.tar.gz` kopije.

Workflow **ne hostuje** aplikaciju: prodavnicu podiže na privremenom GitHub računaru samo da je proveri, pa ga briše. Aplikaciju vidiš samo tamo gde pokreneš `docker compose up -d`. Detalji: [docs/KAKO-RADI.md](docs/KAKO-RADI.md#workflow-images).

## Rezervna kopija PrestaShop zipa

Kopija zvaničnog zipa je sačuvana kao GitHub Release u ovom repou, i iz nje se pravi image:

- Release: [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9)
- SHA256: `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`

## Povezani repoi (rezerva)

- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): fork `PrestaShop/docker` (Dockerfile-ovi; `docker/prestashop/` je spojen iz commita `5351c05`)
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): fork `PrestaShop/PrestaShop` (source kod, grana `8.2.x`)
