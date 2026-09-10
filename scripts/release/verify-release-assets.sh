#!/usr/bin/env bash
# Verify the complete Linux x86_64 release asset set produced by this repository.

set -euo pipefail

readonly expected_assets=(
  "hello_world_c-linux-x86_64"
  "hello_world_cpp-linux-x86_64"
)

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <release-assets-directory>" >&2
  exit 64
fi

asset_dir=$1
if [[ ! -d "$asset_dir" ]]; then
  echo "Release asset directory does not exist: $asset_dir" >&2
  exit 66
fi

for asset in "${expected_assets[@]}"; do
  binary="$asset_dir/$asset"
  checksum="$binary.sha256"

  if [[ ! -f "$binary" ]]; then
    echo "Missing release binary: $binary" >&2
    exit 1
  fi
  if [[ ! -f "$checksum" ]]; then
    echo "Missing checksum file: $checksum" >&2
    exit 1
  fi

  # A checksum file must describe exactly its sibling binary, not another path.
  checksum_name=$(awk 'NF == 2 { print $2; exit }' "$checksum")
  checksum_name=${checksum_name#\*}
  if [[ "$checksum_name" != "$asset" ]]; then
    echo "Checksum file must name $asset: $checksum" >&2
    exit 1
  fi

  (
    cd "$asset_dir"
    sha256sum --check --status "${asset}.sha256"
  ) || {
    echo "Checksum verification failed for $asset" >&2
    exit 1
  }

  echo "Verified $asset"
done
