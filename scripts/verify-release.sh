#!/usr/bin/env bash
set -euo pipefail

release_dir=${1:-.}
cd "$release_dir"

required=(
  openwrt-x86-64-generic-ext4-combined-efi.img.gz
  sha256sums
)

for file in "${required[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "Missing required file: $file" >&2
    exit 1
  fi
done

sha256sum -c sha256sums --ignore-missing

actual=$(sha256sum openwrt-x86-64-generic-ext4-combined-efi.img.gz | awk '{print $1}')
expected='1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310'

if [[ "$actual" != "$expected" ]]; then
  echo "EFI image checksum mismatch." >&2
  exit 1
fi

# GNU gzip reports a known trailing-data warning for this OpenWrt combined
# image, so authenticate the complete decompressed stream instead of trusting
# gzip -t's exit code alone.
set +o pipefail
raw_actual=$(gzip -dc openwrt-x86-64-generic-ext4-combined-efi.img.gz \
  | sha256sum | awk '{print $1}')
set -o pipefail
raw_expected='97d8aa83fde04230a5a1f4381f89523c536ae006d27f46844b0c46253a474c17'

if [[ "$raw_actual" != "$raw_expected" ]]; then
  echo "Decompressed EFI image checksum mismatch." >&2
  exit 1
fi

echo "Release verification passed."
