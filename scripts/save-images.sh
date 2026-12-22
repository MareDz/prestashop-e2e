#!/usr/bin/env bash
# Saves the Docker images to local .tar.gz files, one file per architecture:
#   arm64 - Apple Silicon Macs
#   amd64 - GitHub Actions, most servers and Windows/Intel machines
# Each file contains only its own platform.
# The "images" workflow does this itself and uploads the files to the GitHub Release images-8.2.9.
# Restore: gunzip -c backup/images-<arch>.tar.gz | docker load
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGES=("ghcr.io/maredz/prestashop:8.2.9" "ghcr.io/maredz/mysql:8.0.46")
mkdir -p backup

# Newer Docker versions can save a single platform explicitly.
SAVE_PLATFORM_SUPPORTED=false
if docker image save --help 2>/dev/null | grep -q -- "--platform"; then
  SAVE_PLATFORM_SUPPORTED=true
fi

for arch in amd64 arm64; do
  # Start from a clean state, so no other platform is left locally and ends up in the archive.
  docker image rm "${IMAGES[@]}" > /dev/null 2>&1 || true

  for img in "${IMAGES[@]}"; do
    docker pull --platform "linux/$arch" "$img"
    echo "$img ($arch) -> $(docker inspect --format='{{index .RepoDigests 0}}' "$img")"
  done

  if [ "$SAVE_PLATFORM_SUPPORTED" = true ]; then
    docker image save --platform "linux/$arch" "${IMAGES[@]}" | gzip > "backup/images-$arch.tar.gz"
  else
    docker image save "${IMAGES[@]}" | gzip > "backup/images-$arch.tar.gz"
  fi
  echo "Saved: backup/images-$arch.tar.gz ($(du -h "backup/images-$arch.tar.gz" | cut -f1))"
done

# Finally pull the images for this machine's architecture, so docker compose uses the right ones
docker image rm "${IMAGES[@]}" > /dev/null 2>&1 || true
for img in "${IMAGES[@]}"; do docker pull "$img"; done
