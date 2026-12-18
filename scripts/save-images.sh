#!/usr/bin/env bash
# Cuva Docker image-e u lokalne .tar fajlove, za OBE arhitekture:
#   arm64 - Apple Silicon Mac
#   amd64 - GitHub Actions, vecina servera i Windows/Intel racunara
# Vracanje: docker load -i backup/images-<arch>.tar
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGES=("prestashop/prestashop:8.2.9" "mysql:8.0.46")
mkdir -p backup

for arch in amd64 arm64; do
  saved=()
  for img in "${IMAGES[@]}"; do
    docker pull --platform "linux/$arch" "$img"
    docker tag "$img" "$img-$arch"
    echo "$img ($arch) -> $(docker inspect --format='{{index .RepoDigests 0}}' "$img")"
    saved+=("$img-$arch")
  done
  docker save -o "backup/images-$arch.tar" "${saved[@]}"
  echo "Sacuvano: backup/images-$arch.tar ($(du -h "backup/images-$arch.tar" | cut -f1))"
done

# Na kraju vrati image za arhitekturu ove masine, da docker compose koristi pravi
for img in "${IMAGES[@]}"; do docker pull "$img"; done

echo
echo "Posle 'docker load' na drugoj masini, vrati originalni tag, npr:"
echo "  docker tag prestashop/prestashop:8.2.9-amd64 prestashop/prestashop:8.2.9"
