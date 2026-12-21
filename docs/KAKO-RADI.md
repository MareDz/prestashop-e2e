# Kako sve ovo radi

Objašnjenje celog setupa, za kad zaboraviš. Komande za svakodnevni rad su u [README-u](../README.md).

## Velika slika

```
                        ┌──────────────────────────────┐
                        │  GitHub: MareDz/prestashop-e2e │
                        │                                │
                        │  docker-compose.yml  (recept)  │
                        │  docker/prestashop/  (izvor)   │
                        │  scripts/, backup/clean-db.sql │
                        │  Releases: zip + .tar.gz       │
                        └──────┬──────────────────┬──────┘
                               │                  │
              Run workflow     │                  │  git clone
                               ▼                  ▼
              ┌──────────────────────┐   ┌──────────────────────────┐
              │  GitHub Actions       │   │  Tvoj računar sa Docker-om│
              │  (privremeni računar) │   │                          │
              │  build, test, čuvanje │   │  docker compose up -d    │
              └──────────┬───────────┘   │  http://localhost:8080   │
                         │ push          └────────────▲─────────────┘
                         ▼                            │ pull
              ┌──────────────────────┐                │
              │  GHCR (ghcr.io/maredz)│───────────────┘
              │  gotovi image-i       │
              └──────────────────────┘
```

Ukratko: **repo** je recept, **GitHub Actions** pravi image-e i čuva ih u **GHCR**, a **tvoj računar** ih povuče i pokrene aplikaciju.

## Osnovni pojmovi

| Pojam | Šta je |
|---|---|
| **Image** | Zamrznuta, gotova "mašina": Linux, Apache, PHP i PrestaShop fajlovi, sve već instalirano. Ne menja se. |
| **Kontejner** | Pokrenut image. Iz istog image-a možeš pokrenuti više kontejnera. |
| **Volume** | Mesto gde kontejner čuva podatke (bazu, uploadovane slike) da ne nestanu kad se kontejner ugasi. |
| **Docker Compose** | Alat koji iz `docker-compose.yml` zna koje kontejnere da digne, kako da ih poveže i podesi. |
| **Registry** | "Magacin" image-a na internetu. Docker Hub (`docker.io`) je podrazumevani javni, a GHCR (`ghcr.io`) je GitHub-ov. |
| **Tag** | Ime verzije image-a, npr. `8.2.9` u `prestashop:8.2.9`. Autor ga teoretski može ponovo objaviti sa drugim sadržajem. |
| **Digest** | Jedinstveni otisak tačno jednog image-a (`sha256:...`). Ne može da se promeni. |
| **Dockerfile** | Uputstvo kako se pravi image (koji base image, šta se instalira, šta se kopira). |
| **GitHub Release** | Mesto u repou za velike fajlove (zip, `.tar.gz`) koji ne idu u git. |

## Tri repoa i čemu služe

| Repo | Uloga | Diraš ga? |
|---|---|---|
| **[MareDz/prestashop-e2e](https://github.com/MareDz/prestashop-e2e)** | Glavni repo. Sve što ti treba da pokreneš aplikaciju je ovde. Kasnije i testovi. | Da, svakodnevno |
| [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker) | Fork zvaničnih Dockerfile-ova. Iz njega je spojen `docker/prestashop/`. | Ne, rezerva |
| [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource) | Fork PrestaShop source koda (grana `8.2.x`). | Ne, rezerva |

Za pokretanje aplikacije ti treba **samo `prestashop-e2e` i Docker**. Forkovi su tu samo ako jednog dana zatreba originalni kod.

## Šta se dešava kad pokreneš `docker compose up -d`

1. Docker pročita `docker-compose.yml` iz trenutnog foldera.
2. Vidi dva servisa: `db` (MySQL) i `prestashop`, i image-e koje traže (`ghcr.io/maredz/...`).
3. Ako image-a nema lokalno, povuče ga iz GHCR-a, ili ga napravi iz `docker/prestashop/` ako povlačenje ne uspe.
4. Prvo diže `db` i čeka da baza odgovara (healthcheck).
5. Diže `prestashop`. Pri **prvom** pokretanju PrestaShop se sam instalira u bazu i ubaci demo proizvode (`PS_INSTALL_AUTO: 1`). Ovo traje par minuta.
6. Port 80 iz kontejnera se izlaže kao `localhost:8080` na tvom računaru.

Svako sledeće pokretanje preskače korake 3 i 5, pa traje nekoliko sekundi.

## Build lokalno ili na GitHub Actions

Oba načina koriste **isti** Dockerfile (`docker/prestashop/Dockerfile`) i daju isti image.

| | Lokalno | GitHub Actions |
|---|---|---|
| Komanda | `docker compose build prestashop` | Actions → images → Run workflow |
| Treba Docker na tvom računaru | Da | Ne |
| Gde završi image | Samo na tvom računaru | U GHCR, dostupan svima |
| Arhitektura | Samo tvoja (npr. arm64 na Mac-u) | amd64 i arm64 |
| Kad se koristi | Kad GHCR nije dostupan ili testiraš izmenu Dockerfile-a | Jednom, i ponovo samo kad menjaš verziju |

U svakodnevnom radu **ne builduješ ništa**: `docker compose up -d` samo povuče gotov image iz GHCR-a.

GitHub Actions postoji zato što na službenom laptopu ne smeš da imaš Docker, a image-i moraju negde da se naprave i sačuvaju.

## Workflow `images`

Fajl: [`.github/workflows/images.yml`](../.github/workflows/images.yml). Pokreće se samo ručno: **GitHub → Actions → images → Run workflow**.

GitHub pozajmi privremeni Linux računar i redom pokrene 4 joba:

| Job | Šta radi |
|---|---|
| `mirror` | Kopira zvanične image-e u tvoj GHCR: `mysql:8.0.46`, `php:8.1-apache-bookworm` i `prestashop:8.2.9` (kao `8.2.9-upstream`). Izvori su zaključani po digest-u. Preskače one koji već postoje. |
| `build` | Pravi `ghcr.io/maredz/prestashop:8.2.9` iz `docker/prestashop/`, za amd64 i arm64. arm64 ide kroz emulaciju i traje oko pola sata. |
| `smoke` | Podigne prodavnicu sa GHCR image-ima, proveri da prodavnica i admin odgovaraju, napravi snapshot čiste baze i commituje ga u repo ako još ne postoji. |
| `archive` | Sačuva image-e kao `images-amd64.tar.gz` i `images-arm64.tar.gz` u Release `images-8.2.9`. |

Kad se workflow završi, privremeni računar se briše.

### Gde vidim aplikaciju posle workflow-a?

**Nigde.** Workflow ne hostuje aplikaciju. Prodavnica je na privremenom računaru živela par minuta, samo da bi se proverilo da radi.

Rezultat workflow-a nisu sajt nego **sačuvani image-i i fajlovi**:

| Gde | Šta proveravaš |
|---|---|
| **Actions** tab | Da su sva 4 joba zelena. U logu `smoke` joba piše `Prodavnica: 200` i `Admin: 200` ili `302`. |
| **Packages** (na profilu) | `prestashop`, `mysql`, `php` |
| **Releases** | `images-8.2.9` sa dva `.tar.gz` fajla |
| **Repo** | `backup/clean-db.sql` |

Aplikaciju vidiš samo na računaru gde je pokreneš sa `docker compose up -d`.

### Paketi moraju biti javni

Paketi u GHCR su posle prvog workflow-a **privatni**. Da bi ih drugi računari i CI povukli bez logina: **Packages → paket → Package settings → Change visibility → Public**, za `prestashop`, `mysql` i `php`.

Ako ih ostaviš privatne, na svakom računaru pre pokretanja treba:

```bash
docker login ghcr.io -u MareDz
```

sa GitHub tokenom koji ima `read:packages` dozvolu.

Ako workflow pokreneš ponovo dok su paketi privatni i `mirror` job padne zbog dozvola: u Package settings svakog paketa, pod **Manage Actions access**, dodaj repo `prestashop-e2e` sa dozvolom Write.

## Podaci: kad je baza "fresh"

Baza i fajlovi prodavnice su u Docker volumenima (`db_data`, `ps_data`), a ne u kontejnerima. Zato preživljavaju gašenje.

| Šta uradiš | Baza |
|---|---|
| `docker compose down`, pa `up -d` | Ostaje kakva je bila |
| Restart računara ili gašenje Docker-a | Ostaje |
| `./scripts/db-reset.sh` | Vraća se na čisto stanje iz `backup/clean-db.sql`, za par sekundi |
| `docker compose down -v` | Briše se sve, sledeći `up -d` radi novu instalaciju (par minuta) |

Testovi "prljaju" bazu (novi korisnici, porudžbine). Zato pre test runa pokreneš `./scripts/db-reset.sh`.

## Zaštita: šta ako nešto nestane

Cilj je da aplikacija radi i ako PrestaShop ukloni sve svoje. Imamo više slojeva rezerve:

| Rezerva | Gde | Pokriva |
|---|---|---|
| Gotovi image-i | GHCR `ghcr.io/maredz/...` | Brisanje image-a sa Docker Hub-a |
| `.tar.gz` image-a | Release `images-8.2.9` | I gubitak GHCR-a |
| Izvor image-a | `docker/prestashop/` u repou | Build od nule, bez ičega sa PrestaShop strane |
| PrestaShop zip | Release `prestashop-8.2.9` (SHA256 proveren) | Brisanje zipa sa PrestaShop servera |
| Recept | Ovaj repo na GitHub-u | Gubitak tvog laptopa |
| Kod | Forkovi `PrestaDocker` i `PrestaShopSource` | Brisanje njihovih GitHub repoa |

### Scenariji

**PrestaShop obriše image sa Docker Hub-a.** Ništa se ne menja. Koristimo naše GHCR kopije.

**PrestaShop obriše i zip i repoe.** Ništa se ne menja. Image se pravi iz `docker/prestashop/`, a zip je u našem release-u.

**Nestane GHCR (ili tvoj nalog izgubi pakete).** Skini `.tar.gz` iz Release `images-8.2.9` i učitaj ga:

```bash
gunzip -c images-arm64.tar.gz | docker load   # Apple Silicon
gunzip -c images-amd64.tar.gz | docker load   # Intel, Windows, CI
docker compose up -d
```

**Nestane i GHCR i release.** Napravi image iz izvora:

```bash
docker compose build --build-arg PHP_IMAGE=php:8.1-apache-bookworm prestashop
MYSQL_IMAGE=mysql:8.0.46 docker compose up -d
```

`PHP_IMAGE` i `MYSQL_IMAGE` ovde pokazuju na zvanične image-e sa Docker Hub-a umesto na naše kopije.

### Jedino što nije pod našom kontrolom

Build iz izvora i dalje skida Debian pakete (`apt-get install`) i koristi zvanični `php` image. To su osnovni, široko korišćeni izvori i realno neće nestati. Gotovi image-i (GHCR i `.tar.gz`) ne zavise ni od toga.

## Promena verzije PrestaShop-a

Radi se retko i svesno, jer nova verzija može da promeni stranice i polomi testove.

1. Skini novi zip sa `https://api.prestashop-project.org/assets/prestashop/<verzija>/prestashop.zip`, izračunaj `shasum -a 256` i okači ga kao novi Release `prestashop-<verzija>`.
2. U `docker/prestashop/Dockerfile` promeni `PS_VERSION`, `PS_ZIP_URL` i `PS_ZIP_SHA256`. Ako nova verzija traži drugi PHP ili druge korake, uporedi sa odgovarajućim Dockerfile-om u forku `PrestaDocker` (posle sync-a fork-a sa originalom).
3. Nađi sva mesta sa starom verzijom i promeni ih:

   ```bash
   grep -rn "8.2.9" --exclude-dir=.git .
   ```

   To su `docker-compose.yml`, workflow, `scripts/save-images.sh` i dokumentacija.
4. Obriši `backup/clean-db.sql`, da workflow napravi novi snapshot.
5. Pokreni workflow `images` i proveri da je sve zeleno.

## Česta pitanja

**Da li mi treba Docker da bih pokrenuo aplikaciju?**
Da, na računaru gde je pokrećeš. GitHub Actions samo pravi i čuva image-e.

**Zašto ne mogu da imam Docker na službenom laptopu?**
Sistem za upravljanje računarom je automatski obrisao Docker Desktop. Za velike firme Docker Desktop traži plaćenu licencu. Pitaj IT da li je dozvoljen Colima ili Rancher Desktop.

**Zašto i amd64 i arm64?**
Apple Silicon Mac-ovi su arm64, a GitHub Actions, većina servera i Windows/Intel računari su amd64. Image za pogrešnu arhitekturu ili ne radi ili radi sporo kroz emulaciju.

**Port 8080 je zauzet.**
U `docker-compose.yml` promeni `"8080:80"` u npr. `"8081:80"` i `PS_DOMAIN` u `localhost:8081`, pa `docker compose down -v` i `up -d`. PrestaShop pamti domen u bazi, zato je potrebna nova instalacija.

**Kako da vidim koji image tačno koristim?**

```bash
docker compose images
docker image inspect ghcr.io/maredz/prestashop:8.2.9 --format '{{json .RepoDigests}}'
```
