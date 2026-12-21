# prestashop-e2e

Lokalno okruženje sa PrestaShop prodavnicom za demo UI i API testova.
Ovaj repo je jedino mesto na koje se oslanjaju svi demo projekti: definiše tačnu verziju aplikacije i kako se podiže.

| Komponenta | Verzija |
|---|---|
| PrestaShop | `prestashop/prestashop:8.2.9` (classic tema) |
| MySQL | `mysql:8.0.46` |

Verzije su zaključane namerno. Menjaj ih samo svesno, jer promena verzije može da promeni izgled stranica i polomi testove.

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

Odmah posle prve instalacije, jednom:

```bash
./scripts/db-snapshot.sh
```

Napravi `backup/clean-db.sql`. Taj fajl commituj, da svi demoi kreću iz istog stanja.

Pre svakog test runa:

```bash
./scripts/db-reset.sh
```

## Rezervna kopija image-a

Ako image-i nestanu sa Docker Hub-a, ovo omogućava da se aplikacija i dalje pokreće:

```bash
./scripts/save-images.sh
```

Pravi `backup/images-amd64.tar` (CI, serveri) i `backup/images-arm64.tar` (Apple Silicon). Fajlovi su veliki i ne idu u git. Čuvaj ih na disku ili u cloud-u.

Vraćanje na drugoj mašini:

```bash
docker load -i backup/images-amd64.tar
docker tag prestashop/prestashop:8.2.9-amd64 prestashop/prestashop:8.2.9
docker tag mysql:8.0.46-amd64 mysql:8.0.46
```

## Rezervna kopija PrestaShop zipa

Image `prestashop/prestashop` se pravi iz Dockerfile-a koji skida zvanični zip sa PrestaShop servera. Kopija tog zipa je sačuvana kao GitHub Release u ovom repou:

- Release: [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9)
- SHA256: `fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d`

Ako image i zip nestanu sa PrestaShop strane, image se pravi sam iz forka [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker):

1. U `images/8.2.9/8.1-apache/Dockerfile` zameni `ADD https://api.prestashop-project.org/assets/prestashop/8.2.9/prestashop.zip` linkom na zip iz release-a gore.
2. Base image `prestashop/base:8.1-apache` se pravi iz `base/images/8.1-apache/` u istom forku, ako i on nestane.
3. Pokreni `docker build` u tom folderu i u `docker-compose.yml` koristi dobijeni image.

## Povezani repoi (rezerva)

- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): fork `PrestaShop/docker` (Dockerfile-ovi)
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): fork `PrestaShop/PrestaShop` (source kod, grana `8.2.x`)
