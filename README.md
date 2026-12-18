# prestashop-e2e

Lokalno okruženje sa PrestaShop prodavnicom za demo UI i API testova.
Ovaj repo je jedino mesto na koje se oslanjaju svi demo projekti: definiše tačnu verziju aplikacije i kako se podiže.

| Komponenta | Verzija |
|---|---|
| PrestaShop | `prestashop/prestashop:8.2.9` (classic tema) |
| MySQL | `mysql:8.0.46` |

Verzije su zaključane namerno. Menjaj ih samo svesno, jer promena verzije može da promeni izgled stranica i polomi testove.

## Preduslovi

- [Docker Desktop](https://www.docker.com/products/docker-desktop/)

## Pokretanje

```bash
docker compose up -d
```

Prvo pokretanje instalira PrestaShop i traje nekoliko minuta. Napredak:

```bash
docker compose logs -f prestashop
```

| | URL |
|---|---|
| Prodavnica | http://localhost:8080 |
| Admin | http://localhost:8080/admin-dev |

Admin nalog (samo za lokal): `demo@example.com` / `demo_admin_123`.

Gašenje (podaci ostaju): `docker compose down`
Potpuno brisanje podataka: `docker compose down -v`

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

## Povezani repoi (rezerva)

- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): fork `PrestaShop/docker` (Dockerfile-ovi)
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): fork `PrestaShop/PrestaShop` (source kod, grana `8.2.x`)
