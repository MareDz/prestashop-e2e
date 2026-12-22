#!/usr/bin/env bash
# Saves the Docker images to local .tar.gz files, for BOTH architectures:
#   arm64 - Apple Silicon Macs
#   amd64 - GitHub Actions, most servers and Windows/Intel machines
# The "images" workflow does this itself and uploads the files to the GitHub Release images-8.2.9.
# Restore: gunzip -c backup/images-<arch>.tar.gz | docker load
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
  echo "Saved: backup/images-$arch.tar.gz ($(du -h "backup/images-$arch.tar.gz" | cut -f1))"
done

# Finally pull the image for this machine's architecture, so docker compose uses the right one
for img in "${IMAGES[@]}"; do docker pull "$img"; done
