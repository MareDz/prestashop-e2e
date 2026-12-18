#!/usr/bin/env bash
# Vraca bazu na cisto stanje iz snapshot-a. Pokreci pre test runa.
set -euo pipefail
cd "$(dirname "$0")/.."

docker compose exec -T db mysql -uroot -padmin < backup/clean-db.sql
echo "Baza vracena na cisto stanje."
