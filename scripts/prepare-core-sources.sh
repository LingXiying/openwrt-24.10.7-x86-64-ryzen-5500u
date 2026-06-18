#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /path/to/this-repository" >&2
  exit 2
fi

repo_root=$(cd "$1" && pwd)
openwrt_root=$(pwd)

if [[ ! -x "$openwrt_root/scripts/feeds" || ! -d "$openwrt_root/package" ]]; then
  echo "Run this script from the root of an OpenWrt source tree." >&2
  exit 1
fi

background="$repo_root/assets/argon-bg1.jpg"
expected_bg_sha='972e385fcf82c4dfebc0980aedd6edad599fea7e95d9e9be81a45ebefa518812'

echo "$expected_bg_sha  $background" | sha256sum -c -

mkdir -p package/custom

rm -rf package/feeds/luci/luci-theme-argon package/custom/luci-theme-argon
git clone https://github.com/jerrykuku/luci-theme-argon.git package/custom/luci-theme-argon
git -C package/custom/luci-theme-argon checkout adcd445a010da4de2bb7a5c4a32435dd87f9d4c0

rm -rf package/feeds/luci/luci-app-argon-config package/custom/luci-app-argon-config
git clone https://github.com/jerrykuku/luci-app-argon-config.git package/custom/luci-app-argon-config
git -C package/custom/luci-app-argon-config checkout 3e099a37c3f71d0de677f1b6b0f4bffd57d91dac

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT
git clone https://github.com/vernesong/OpenClash.git "$tmp_dir/OpenClash"
git -C "$tmp_dir/OpenClash" checkout d1d9cadae951aea63c2002b353e20548a778e7dc
rm -rf package/custom/luci-app-openclash
cp -a "$tmp_dir/OpenClash/luci-app-openclash" package/custom/

install -m 0644 "$background" \
  package/custom/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg

echo "$expected_bg_sha  package/custom/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg" \
  | sha256sum -c -

echo "Pinned theme and OpenClash sources are ready."
echo "Apply configs/config.buildinfo as .config, then run make defconfig."
