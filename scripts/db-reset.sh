#!/usr/bin/env bash
# Restores the database to the clean state from the snapshot. Run before each test run.
set -euo pipefail
cd "$(dirname "$0")/.."

docker compose exec -T db mysql -uroot -padmin < backup/clean-db.sql
echo "Database restored to the clean state."
