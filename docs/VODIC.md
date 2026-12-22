# Vodič: PrestaShop okruženje za demo test automatizacije

Ovaj dokument je za nekoga ko projekat vidi **prvi put**. Objašnjava šta je cilj, šta je urađeno, **zašto** je urađeno baš tako, i kako da sve pokreneš od nule.

- Za svakodnevne komande: [README](../README.md)
- Za tehničke detalje i scenarije oporavka: [KAKO-RADI.md](KAKO-RADI.md)

---

## Sadržaj

1. [Cilj](#1-cilj)
2. [Problem koji rešavamo](#2-problem-koji-rešavamo)
3. [Izbor aplikacije](#3-izbor-aplikacije)
4. [Osnovni pojmovi pre nego što nastaviš](#4-osnovni-pojmovi-pre-nego-što-nastaviš)
5. [Šta smo uradili i zašto, korak po korak](#5-šta-smo-uradili-i-zašto-korak-po-korak)
6. [Kako izgleda krajnji rezultat](#6-kako-izgleda-krajnji-rezultat)
7. [Vodič: pokretanje od nule](#7-vodič-pokretanje-od-nule)
8. [Kada nešto ne radi](#8-kada-nešto-ne-radi)
9. [Šta dalje](#9-šta-dalje)
10. [Rečnik](#10-rečnik)

---

## 1. Cilj

Napraviti **demo test automatizacije u Pythonu**, za UI i za API testove, nad realističnom web prodavnicom.

Glavni zahtev: **aplikacija nad kojom testiramo mora da bude potpuno pod našom kontrolom.** Demo mora da radi i za godinu dana, bez obzira na to šta autori aplikacije urade.

## 2. Problem koji rešavamo

Za vežbu automatizacije postoji mnogo javnih sajtova. Problem je što su to **tuđi sajtovi**:

- Vlasnik može da ih ugasi, promeni ili prestane da održava.
- Mnogi nemaju javan source kod, pa ih ne možeš pokrenuti kod sebe.
- Dele ih hiljade ljudi, pa se podaci menjaju ispod tvojih testova.

Primer: sajt `qacloud.dev` deluje odlično za vežbu, ali na njemu nema linka ka source kodu, ne pominje se Docker, nije navedeno ko ga vodi i nema uslova korišćenja. Ako ga sutra ugase, demo napravljen nad njim prestaje da radi.

Zato tražimo aplikaciju koja je **open source** i koja može da se **pokrene lokalno**. Onda pravimo **sopstvene kopije** svega što joj treba.

## 3. Izbor aplikacije

Razmatrane opcije:

| Aplikacija | UI | API | Zašto nije izabrana / napomena |
|---|---|---|---|
| qacloud.dev | ✅ | ✅ | Nema source koda, ne može da se pokrene lokalno |
| Practice Software Testing (Toolshop) | ✅ | ✅ (Swagger) | Odlična, ali licenca ne dozvoljava javno hostovanje bez dozvole autora |
| Restful Booker Platform | ✅ | ✅ | Dobra za API i mikroservise, UI je jednostavniji |
| RealWorld (Conduit) | ✅ | ✅ | Dobra, ali "blog" aplikacija, manje realistična za e-commerce |
| Sauce Demo (Swag Labs) | ✅ | ❌ | Samo frontend, nema backend ni API |
| **PrestaShop** | ✅ | ✅ (Webservice) | **Izabrana** |

**Zašto PrestaShop:**

- Sajt https://teststore.automationtesting.co.uk, popularan za vežbu, zapravo je obična PrestaShop instalacija. Lokalno dobijamo praktično istu prodavnicu.
- **Open source** je, sa velikom zajednicom i kompanijom iza sebe, i postoji više od 15 godina.
- Ima zvaničan Docker image, pa se pokreće jednom komandom.
- **Realističan UI**: registracija, login, pretraga, filteri, varijante proizvoda, korpa, checkout u više koraka, admin panel. Odličan za pokazivanje dobrih praksi (stabilni lokatori, čekanja, Page Object Model).
- Ima **pravu bazu** (MySQL) i ugrađen **Webservice API**, pa u istoj aplikaciji mogu da se testiraju UI, API i podaci.

Izabrana je verzija **8.2.9**, jer ima "classic" temu, isti izgled kao teststore sajt.

## 4. Osnovni pojmovi pre nego što nastaviš

Ako nisi radio sa Docker-om, ovo je dovoljno za razumevanje ostatka:

- **Docker**: alat koji pokreće aplikacije u izolovanim "kutijama", bez instaliranja PHP-a, MySQL-a i ostalog na računar.
- **Image**: gotova, zamrznuta kutija u kojoj je sve već instalirano (Linux, Apache, PHP, PrestaShop). Kao instalacioni disk.
- **Kontejner**: pokrenut image. Kao program koji radi.
- **Volume**: mesto gde kontejner čuva podatke (bazu) da ne nestanu kad se ugasi.
- **Docker Compose**: alat koji iz jednog fajla (`docker-compose.yml`) zna koje kontejnere da digne i kako da ih poveže. U našem slučaju dva: baza i prodavnica.
- **Registry**: "magacin" image-a na internetu. **Docker Hub** je podrazumevani javni magacin, a **GHCR** (GitHub Container Registry) je GitHub-ov, na našem nalogu.
- **Dockerfile**: uputstvo kako se pravi image.
- **Fork**: kopija tuđeg GitHub repoa na tvom nalogu.
- **GitHub Release**: mesto u repou za velike fajlove koji ne idu u git (zip, arhive).
- **GitHub Actions**: GitHub-ovi besplatni privremeni računari koji pokreću automatizovane poslove (workflow) iz repoa.

Detaljnija tabela je u [KAKO-RADI.md](KAKO-RADI.md#osnovni-pojmovi), a kratke definicije na kraju ovog dokumenta.

## 5. Šta smo uradili i zašto, korak po korak

### Korak 1: Forkovi PrestaShop repoa

**Šta:** napravljena su dva forka na GitHub-u:
- [MareDz/PrestaShopSource](https://github.com/MareDz/PrestaShopSource): source kod PrestaShop-a (grana `8.2.x`)
- [MareDz/PrestaDocker](https://github.com/MareDz/PrestaDocker): Dockerfile-ovi od kojih PrestaShop pravi svoje Docker image-e

**Zašto:** kad se originalni javni repo obriše, GitHub **ne briše javne forkove**. Tako uvek imamo kod.

**Ograničenje koje smo otkrili:** sami forkovi **nisu dovoljni** da bi se aplikacija pokrenula. Dockerfile iz forka skida PrestaShop zip sa servera PrestaShop-a, a forkovi ne kopiraju release fajlove. Ako PrestaShop ukloni zip, build iz forka pada. Zato su potrebni i sledeći koraci.

### Korak 2: Glavni repo `prestashop-e2e`

**Šta:** nov, naš repo [MareDz/prestashop-e2e](https://github.com/MareDz/prestashop-e2e). U njemu je `docker-compose.yml`, "recept" koji kaže:
- koje image-e da pokrene (PrestaShop i MySQL)
- kako da ih podesi (automatska instalacija, admin nalog, jezik, država)
- na kom portu da bude prodavnica (`localhost:8080`)
- gde da čuva podatke (volumeni)

**Zašto nov repo, a ne izmene u forku:** forkovi ostaju netaknuti, kao verna kopija originala. Naš repo je mali i sadrži samo ono što je **naše**: setup, skripte, dokumentaciju, a kasnije i testove.

**Zašto se ne spaja source kod u ovaj repo:** za pokretanje nije potreban, jer se aplikacija pokreće iz gotovog image-a. Source bi samo dodao stotine MB.

### Korak 3: Zaključane verzije

**Šta:** u `docker-compose.yml` je tačna verzija (`8.2.9`, `8.0.46`), a ne `latest`.

**Zašto:** `latest` znači "šta god je autor poslednje objavio". Danas je to jedna verzija, za tri meseca druga, sa drugačijim stranicama, i testovi počnu da padaju bez ikakve naše izmene. Primer koji smo videli na Docker Hub-u: PrestaShop tagovi poput `9.2.x` i `nightly` se **rebuilduju svakog dana**. Sa zaključanom verzijom dobijamo istu aplikaciju svuda i uvek.

U workflow-u su izvorni image-i zaključani još strože, **po digest-u**, jedinstvenom otisku koji ne može da se promeni.

### Korak 4: Skripte za bazu i rezervne kopije

**Šta:** u `scripts/`:
- `db-snapshot.sh`: sačuva bazu odmah posle instalacije (čisto stanje)
- `db-reset.sh`: vrati bazu na čisto stanje za par sekundi
- `save-images.sh`: sačuva image-e kao arhive, za obe arhitekture računara

**Zašto:** testovi "prljaju" bazu (novi korisnici, porudžbine), a podaci u Docker-u ostaju i posle gašenja. Svaki test run treba da krene iz istog, poznatog stanja.

### Korak 5: Docker nije dozvoljen na službenom laptopu

**Šta se desilo:** Docker Desktop je instaliran na službeni laptop, ali ga je sistem za upravljanje računarom (IT) automatski obrisao dok je radio. Docker Desktop je besplatan za ličnu upotrebu i male firme, ali za firme sa više od 250 zaposlenih ili više od 10 miliona dolara prihoda traži plaćenu licencu.

**Odluka:** ne zaobilaziti pravila firme. Image-i se umesto toga prave na **GitHub Actions**, a aplikacija se lokalno pokreće samo na računaru gde je Docker dozvoljen. Besplatne alternative za lokalni rad su **Colima** i **Rancher Desktop**, uz proveru sa IT-om.

### Korak 6: Rezervna kopija PrestaShop zipa

**Šta:** zvanični `prestashop.zip` za verziju 8.2.9 (79 MB) je skinut sa PrestaShop servera i okačen kao GitHub Release [`prestashop-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/prestashop-8.2.9) u našem repou, sa SHA256 otiskom:

```
fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d
```

**Zašto:** iz tog zipa se pravi Docker image (Korak 1 objašnjava da ga forkovi nemaju). SHA256 je dokaz da je fajl identičan originalu. GitHub ga je pri uploadu sam izračunao i otisci se poklapaju.

### Korak 7: Sopstveni Dockerfile u repou

**Šta:** u `docker/prestashop/` je kompletan Dockerfile sa svim pomoćnim skriptama, spojen iz dva Dockerfile-a iz forka `PrestaDocker` (osnovni PHP/Apache deo i PrestaShop 8.2.9 deo). Razlike u odnosu na original:
- zip se skida iz **našeg** Release-a, a ne sa PrestaShop servera
- pri buildu se proverava SHA256 zipa, pa build pada ako je fajl promenjen
- PHP osnovni image se uzima iz naše kopije u GHCR-u

**Zašto:** sad image možemo da napravimo **sami, bez ičega sa PrestaShop strane**.

### Korak 8: GHCR i workflow `images`

**Šta:** workflow [`.github/workflows/images.yml`](../.github/workflows/images.yml) se pokreće ručno na GitHub-u i radi 4 posla:

1. **`mirror`**: kopira zvanične image-e (MySQL, PHP, PrestaShop) u naš GHCR
2. **`build`**: pravi naš PrestaShop image iz `docker/prestashop/`, za amd64 i arm64
3. **`smoke`**: podigne prodavnicu i proveri da prodavnica i admin rade, pa napravi snapshot čiste baze i commituje ga
4. **`archive`**: sačuva image-e kao `.tar.gz` u Release [`images-8.2.9`](https://github.com/MareDz/prestashop-e2e/releases/tag/images-8.2.9)

`docker-compose.yml` je prebačen da koristi naše GHCR image-e (`ghcr.io/maredz/...`), a paketi su postavljeni kao javni, pa ih svako povlači bez logina.

**Zašto GitHub Actions:** image-i moraju negde da se naprave, a na službenom laptopu nema Docker-a. GitHub Actions daje besplatan privremeni računar sa Docker-om.

**Zašto i amd64 i arm64:** Apple Silicon Mac-ovi su arm64, a GitHub Actions, serveri i Windows/Intel računari su amd64. Image mora da postoji za obe.

**Problem na koji smo naišli:** prvi run je pao na `mirror` sa `403 Forbidden / denied`. Workflow je napravio nov paket u GHCR-u, ali paket nije bio povezan sa repoom, pa workflow nije imao pravo upisa. Rešenje: kopije dobijaju oznaku `org.opencontainers.image.source` sa linkom na repo, po kojoj GitHub povezuje paket sa repoom. Prazan paket od neuspelog pokušaja je ručno sređen u podešavanjima paketa. Drugi run je prošao u celosti.

### Korak 9: Dokumentacija

README (svakodnevne komande), [KAKO-RADI.md](KAKO-RADI.md) (tehnička referenca), [NEXT_STEPS.md](../NEXT_STEPS.md) (stanje i plan, i za nastavak u novoj Claude Code sesiji na drugom računaru) i ovaj vodič.

## 6. Kako izgleda krajnji rezultat

```
GitHub
├── MareDz/prestashop-e2e         ← glavni repo (koristiš ga)
│   ├── docker-compose.yml         recept za pokretanje
│   ├── docker/prestashop/         izvor našeg image-a
│   ├── scripts/                   snapshot, reset, backup
│   ├── backup/clean-db.sql        čisto stanje baze
│   ├── .github/workflows/         workflow "images"
│   ├── docs/                      dokumentacija
│   └── Releases
│       ├── prestashop-8.2.9       zip PrestaShop-a (+ SHA256)
│       └── images-8.2.9           image-i kao .tar.gz (amd64, arm64)
│
├── Packages (GHCR, javni)
│   ├── ghcr.io/maredz/prestashop  8.2.9 (naš build), 8.2.9-upstream (kopija zvaničnog)
│   ├── ghcr.io/maredz/mysql       8.0.46
│   └── ghcr.io/maredz/php         8.1-apache-bookworm
│
├── MareDz/PrestaDocker            ← fork, rezerva
└── MareDz/PrestaShopSource        ← fork, rezerva
```

**Šta to znači u praksi:** aplikacija je pod našom kontrolom na više nezavisnih mesta. Ako PrestaShop obriše image-e, zip i repoe, ništa se kod nas ne menja.

| Ako nestane... | Šta koristimo |
|---|---|
| Image na Docker Hub-u | Naše kopije u GHCR (to se već koristi) |
| PrestaShop zip ili repoi | Naš Release i naš Dockerfile |
| Naš GHCR | `.tar.gz` iz Release-a `images-8.2.9` |
| I GHCR i Release | Build iz `docker/prestashop/` |
| Tvoj laptop | Sve je na GitHub-u |

Komande za svaki scenario su u [KAKO-RADI.md](KAKO-RADI.md#scenariji).

**Važno razumeti:** GitHub Actions **pravi i čuva** image-e, ali **ne hostuje** prodavnicu. Prodavnicu vidiš samo na računaru gde je pokreneš.

## 7. Vodič: pokretanje od nule

Pretpostavka: računar na kom smeš da imaš Docker. Na službenom računaru prvo proveri sa IT-om.

### 7.1 Instaliraj Docker

Izaberi jednu varijantu:

| Varijanta | Kome odgovara | Instalacija (macOS sa Homebrew-om) |
|---|---|---|
| Docker Desktop | Lični računar ili firma sa licencom | `brew install --cask docker-desktop`, pa otvori Docker iz Applications i prihvati uslove |
| Colima | Besplatno, bez grafičkog interfejsa | `brew install colima docker docker-compose`, pa `colima start --cpu 4 --memory 6` |
| Rancher Desktop | Besplatno, sa grafičkim interfejsom | Sa https://rancherdesktop.io |

Na Windows-u i Linux-u: Docker Desktop ili Rancher Desktop sa njihovih sajtova.

Provera:

```bash
docker compose version
```

Treba da ispiše verziju, npr. `Docker Compose version v5.x`.

### 7.2 Preuzmi repo

Treba ti `git` (na Mac-u dolazi sa Xcode Command Line Tools).

```bash
git clone https://github.com/MareDz/prestashop-e2e.git
cd prestashop-e2e
```

### 7.3 Pokreni prodavnicu

```bash
docker compose up -d
```

Prvi put Docker skida image-e (oko 1 GB) i instalira PrestaShop u bazu, pa traje nekoliko minuta. Napredak:

```bash
docker compose logs -f prestashop
```

Iz logova izlaziš sa `Ctrl+C`, a prodavnica nastavlja da radi.

Provera da oba kontejnera rade (status `Up`):

```bash
docker compose ps
```

### 7.4 Otvori u browseru

| | URL |
|---|---|
| Prodavnica | http://localhost:8080 |
| Admin panel | http://localhost:8080/admin-dev |

Admin nalog (samo za lokal): `demo@example.com` / `demo_admin_123`.

### 7.5 Vrati bazu na čisto stanje

Pre svakog test runa, ili kad god hoćeš svežu prodavnicu:

```bash
./scripts/db-reset.sh
```

### 7.6 Ugasi

```bash
docker compose down
```

Podaci ostaju. Sledeći `docker compose up -d` traje par sekundi.

Sve iz početka (briše bazu, sledeće pokretanje radi novu instalaciju):

```bash
docker compose down -v
```

Ako koristiš Colima, na kraju ugasi i nju: `colima stop`.

## 8. Kada nešto ne radi

| Simptom | Uzrok i rešenje |
|---|---|
| `command not found: docker` | Docker nije instaliran ili nije pokrenut. Otvori Docker Desktop / Rancher, ili `colima start`. |
| `Cannot connect to the Docker daemon` | Docker aplikacija nije pokrenuta. Pokreni je i sačekaj da piše "Engine running". |
| `localhost:8080` se ne otvara odmah posle `up -d` | Instalacija još traje. Prati `docker compose logs -f prestashop`. |
| `port is already allocated` | Port 8080 koristi nešto drugo. U `docker-compose.yml` promeni `"8080:80"` i `PS_DOMAIN` na drugi port, pa `docker compose down -v` i `up -d`. |
| `denied` ili `unauthorized` pri povlačenju image-a | Paketi u GHCR nisu javni. Stavi ih na Public, ili `docker login ghcr.io -u MareDz` sa tokenom koji ima `read:packages`. |
| Prodavnica radi, ali su podaci "čudni" od starih testova | `./scripts/db-reset.sh` |
| Sve je pokvareno i ne znaš zašto | `docker compose down -v`, pa `docker compose up -d` (nova instalacija) |
| Workflow `images` pao | Otvori run na GitHub-u, raširi crveni korak i pročitaj poslednje linije loga. Za `403 denied` vidi [KAKO-RADI.md](KAKO-RADI.md#paketi-moraju-biti-javni). |

## 9. Šta dalje

Okruženje je gotovo. Sledeći korak je sam demo, u ovom istom repou:

- **pytest** kao osnova, sa markerima `ui` i `api` da se pokreću odvojeno
- **Playwright** za UI testove, sa Page Object Model-om (početna, proizvod, korpa, checkout)
- **httpx** ili **requests** za API (PrestaShop Webservice), i **pydantic** za validaciju odgovora
- **Allure** za izveštaje
- **GitHub Actions** workflow koji podigne prodavnicu, vrati čistu bazu, pokrene testove i objavi izveštaj
- Hibridni scenario: podatak kreiran preko API-ja, pa proveren kroz UI

## 10. Rečnik

| Pojam | Objašnjenje |
|---|---|
| amd64 / arm64 | Arhitekture procesora. arm64: Apple Silicon Mac. amd64: Intel/AMD, serveri, GitHub Actions. |
| Container / kontejner | Pokrenut image. |
| Digest | Jedinstveni otisak image-a (`sha256:...`), ne može da se promeni. |
| Docker Compose | Pokreće više povezanih kontejnera iz jednog fajla. |
| Docker Hub | Podrazumevani javni registry (`docker.io`). |
| Dockerfile | Uputstvo za pravljenje image-a. |
| Fork | Kopija tuđeg repoa na tvom GitHub nalogu. |
| GHCR | GitHub Container Registry (`ghcr.io`), registry na GitHub nalogu. |
| GitHub Actions | Automatizovani poslovi (workflow) na GitHub-ovim privremenim računarima. |
| Image | Gotova, nepromenljiva "kutija" sa aplikacijom i svim što joj treba. |
| Release | Mesto u GitHub repou za velike fajlove. |
| SHA256 | Otisak fajla. Ako se fajl promeni i za jedan bajt, otisak je potpuno drugačiji. |
| Smoke test | Brza provera da aplikacija uopšte radi. |
| Snapshot baze | Sačuvano stanje baze u jednom trenutku, ovde odmah posle instalacije. |
| Tag | Ime verzije image-a, npr. `8.2.9`. |
| Volume | Trajno skladište podataka kontejnera. |
| Workflow | Niz automatizovanih koraka u GitHub Actions, definisan u `.github/workflows/`. |
