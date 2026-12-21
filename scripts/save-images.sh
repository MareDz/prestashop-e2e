#!/usr/bin/env bash
# Cuva Docker image-e u lokalne .tar.gz fajlove, za OBE arhitekture:
#   arm64 - Apple Silicon Mac
#   amd64 - GitHub Actions, vecina servera i Windows/Intel racunara
# Workflow "images" ovo radi sam i postavlja fajlove u GitHub Release images-8.2.9.
# Vracanje: gunzip -c backup/images-<arch>.tar.gz | docker load
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGES=("ghcr.io/maredz/prestashop:8.2.9" "ghcr.io/maredz/mysql:8.0.46")
mkdir -p backup

for arch in amd64 arm64; do
  for img in "${IMAGES[@]}"; do
    docker pull --platform "linux/$arch" "$img"
    echo "$img ($arch) -> $(docker inspect --format='{{index .RepoDigests 0}}' "$img")"
  done
  docker save "${IMAGES[@]}" | gzip > "backup/images-$arch.tar.gz"
  echo "Sacuvano: backup/images-$arch.tar.gz ($(du -h "backup/images-$arch.tar.gz" | cut -f1))"
done

# Na kraju vrati image za arhitekturu ove masine, da docker compose koristi pravi
for img in "${IMAGES[@]}"; do docker pull "$img"; done
