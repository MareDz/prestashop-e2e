#!/usr/bin/env bash
# Takes a database snapshot (clean state right after installation).
# Run it ONCE, right after the first successful installation.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p backup
docker compose exec -T db mysqldump -uroot -padmin --databases prestashop > backup/clean-db.sql
echo "Snapshot saved: backup/clean-db.sql"
