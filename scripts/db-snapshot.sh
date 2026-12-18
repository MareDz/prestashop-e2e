#!/usr/bin/env bash
# Pravi snapshot baze (cisto stanje posle instalacije).
# Pokreni JEDNOM, odmah posle prve uspesne instalacije.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p backup
docker compose exec -T db mysqldump -uroot -padmin --databases prestashop > backup/clean-db.sql
echo "Snapshot sacuvan: backup/clean-db.sql"
