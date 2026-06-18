# Build Process

English | [简体中文](BUILD.zh-CN.md)

## 1. Goal

Build an official OpenWrt 24.10.7 ext4 combined EFI image for a Ryzen 5 5500U x86-64 mini PC, including:

- Simplified Chinese LuCI.
- Argon 2.4.3 with the Haiibo-style background.
- OpenClash and a Mihomo Meta core.
- AdGuard Home, Docker/Dockerman, and iStore.
- Graphical monitoring, Intel i226-V support, WireGuard, SQM, and mwan3.
- ext4 tools required to expand the root filesystem after physical installation.

## 2. Pinned Sources

| Component | Version/commit |
| --- | --- |
| OpenWrt | tag `v24.10.7`, commit `b40dfac0a31695596f7c1f5f1519302ca8237f6e` |
| packages feed | `0c8f5f2ed91600b04ba639ef9c4c5ced3286cb3b` |
| LuCI feed | `3cf713a30bf456af74f9393096c2f7eb770b3ae2` |
| routing feed | `cd05be684e670095d20663d1c41766cf8b54de61` |
| telephony feed | `92892fa285360b8981f62bf4e0a097e6449e7e33` |
| Argon | tag `v2.4.3`, commit `adcd445a010da4de2bb7a5c4a32435dd87f9d4c0` |
| Argon config | commit `3e099a37c3f71d0de677f1b6b0f4bffd57d91dac` |
| OpenClash 0.47.097 | version commit `d1d9cadae951aea63c2002b353e20548a778e7dc` |
| Haiibo `bg1.jpg` | blob `695060e96e81debea52a1b42a64b6566789b1bd5` |

The complete feed snapshot is in [`configs/feeds.buildinfo`](../configs/feeds.buildinfo).

## 3. Build Host

Ubuntu 22.04 or 24.04 x86-64 is recommended. Build as a normal user, not root. Allocate at least 4 CPU threads, 8 GB RAM, and 80 GB of free disk space.

Example dependencies:

```sh
sudo apt update
sudo apt install -y \
  build-essential clang flex bison g++ gawk gcc-multilib gettext \
  git libncurses-dev libssl-dev python3 python3-distutils rsync \
  unzip zlib1g-dev file wget curl jq subversion swig time xsltproc \
  zstd qemu-system-x86 ovmf
```

Package names may vary slightly between Ubuntu versions. Refer to the official OpenWrt build system documentation:

https://openwrt.org/docs/guide-developer/toolchain/install-buildsystem

## 4. Prepare the OpenWrt Tree

```sh
export WORKDIR="$HOME/openwrt-build"
mkdir -p "$WORKDIR"
cd "$WORKDIR"

git clone https://github.com/openwrt/openwrt.git openwrt-24.10.7
cd openwrt-24.10.7
git checkout b40dfac0a31695596f7c1f5f1519302ca8237f6e

./scripts/feeds update -a
./scripts/feeds install -a
```

The commits in `feeds.buildinfo` are the versions recorded by the successful build. If feed branches move, check out each listed commit before installing feeds.

## 5. Replace Argon and OpenClash

The failed image used Argon 1.8.3. Its legacy dispatcher calls crash under the OpenWrt 24.10 LuCI/ucode runtime:

```text
Failed to execute template 'themes/argon/header'
/usr/lib/lua/luci/dispatcher.lua:68: attempt to index global '__entries' (a nil value)
```

Replace the old feed package with Argon 2.4.3 and its ucode templates:

```sh
mkdir -p package/custom
rm -rf package/feeds/luci/luci-theme-argon package/custom/luci-theme-argon
git clone https://github.com/jerrykuku/luci-theme-argon.git \
  package/custom/luci-theme-argon
git -C package/custom/luci-theme-argon checkout \
  adcd445a010da4de2bb7a5c4a32435dd87f9d4c0

rm -rf package/feeds/luci/luci-app-argon-config package/custom/luci-app-argon-config
git clone https://github.com/jerrykuku/luci-app-argon-config.git \
  package/custom/luci-app-argon-config
git -C package/custom/luci-app-argon-config checkout \
  3e099a37c3f71d0de677f1b6b0f4bffd57d91dac

git clone https://github.com/vernesong/OpenClash.git /tmp/OpenClash
git -C /tmp/OpenClash checkout d1d9cadae951aea63c2002b353e20548a778e7dc
rm -rf package/custom/luci-app-openclash
cp -a /tmp/OpenClash/luci-app-openclash package/custom/
```

Replace the background and verify it:

```sh
curl -fL \
  https://raw.githubusercontent.com/haiibo/OpenWrt/main/images/bg1.jpg \
  -o package/custom/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg

echo '972e385fcf82c4dfebc0980aedd6edad599fea7e95d9e9be81a45ebefa518812  package/custom/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg' \
  | sha256sum -c -
```

## 6. Configuration

[`configs/config.buildinfo`](../configs/config.buildinfo) is the final diffconfig. It includes the target, filesystem, package selections, and `CONFIG_TARGET_ROOTFS_PARTSIZE=4096`.

```sh
cp /path/to/repository/configs/config.buildinfo .config
make defconfig
make diffconfig
```

Pre-build checks:

```sh
grep -E 'CONFIG_TARGET_x86_64=y|CONFIG_TARGET_ROOTFS_PARTSIZE=4096' .config
grep -E 'CONFIG_PACKAGE_luci-theme-argon=y|CONFIG_PACKAGE_luci-app-openclash=y' .config
```

The image also uses third-party LuCI packages. Standard OpenWrt build artifacts preserve package versions but not every custom package's source commit. Without the original build tree, use [`configs/openwrt-x86-64-generic.manifest`](../configs/openwrt-x86-64-generic.manifest) as a compatibility baseline rather than claiming a bit-for-bit rebuild.

## 7. Compile

```sh
make download -j8
find dl -size -1024c -type f -print

make -j"$(nproc)" V=s 2>&1 | tee build.log
```

If the parallel build fails, retry with one job for a clear error:

```sh
make -j1 V=s
```

Artifacts are written to:

```text
bin/targets/x86/64/
```

## 8. Verify Artifacts

```sh
cd bin/targets/x86/64
sha256sum -c sha256sums
gzip -t openwrt-x86-64-generic-ext4-combined-efi.img.gz
```

Expected SHA256 for the compressed EFI image:

```text
1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310
```

## 9. QEMU/OVMF Validation

Use snapshot mode so validation does not modify the final image:

```sh
gzip -dk openwrt-x86-64-generic-ext4-combined-efi.img.gz

qemu-system-x86_64 \
  -machine q35,accel=kvm \
  -cpu host -smp 2 -m 2048 \
  -bios /usr/share/OVMF/OVMF_CODE.fd \
  -snapshot \
  -drive file=openwrt-x86-64-generic-ext4-combined-efi.img,format=raw,if=virtio \
  -nic user,model=e1000 \
  -nic user,model=e1000 \
  -nographic
```

Acceptance checks:

- UEFI boot completes.
- `br-lan` and WAN/LAN device logic are correct.
- LuCI login and dashboard pages render correctly.
- `/usr/share/ucode/luci/template/themes/argon/header.ut` exists.
- The legacy `/usr/lib/lua/luci/view/themes/argon/header.htm` is absent.
- Pages contain no `Unhandled exception`, `__entries`, or `Failed to execute template` errors.
- `/www/luci-static/argon/img/bg1.jpg` matches the expected SHA256.
- `/etc/openclash/core/clash_meta` exists, is executable, and prints its version.

## 10. Actual Validation Result

- QEMU boot, SSH, LuCI, Argon, and background checksum passed.
- The physical system booted in UEFI mode.
- The root filesystem was successfully expanded offline from Ubuntu Live.
- The performance CPU policy passed sustained thermal and fan stability testing.

See the manifest for exact package versions and [`checksums/sha256sums`](../checksums/sha256sums) for all generated image checksums.
