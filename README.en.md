# OpenWrt 24.10.7 for Ryzen 5 5500U x86-64

English | [简体中文](README.md)

This repository documents the build, installation, and validation of an OpenWrt x86-64 image for an AMD Ryzen 5 5500U mini PC with four 2.5 GbE ports. The image is based on official OpenWrt `v24.10.7`, uses Argon `2.4.3` compatible with the LuCI/ucode runtime, and was validated in both QEMU and on the physical Ryzen 5 5500U system.

> This is not an official release from OpenWrt, Haiibo, Argon, or OpenClash. Disk writing and partition commands are destructive. Always identify the target disk before running them.

![Argon background](assets/argon-bg1.jpg)

## Build Summary

| Item | Value |
| --- | --- |
| OpenWrt | `24.10.7` / `r29197-ab4c7d6af7` |
| Source commit | `b40dfac0a31695596f7c1f5f1519302ca8237f6e` |
| Linux | `6.6.141` |
| Target | `x86/64` |
| Profile | `generic` |
| Root filesystem | ext4, 4096 MB at build time |
| Primary image | `openwrt-x86-64-generic-ext4-combined-efi.img.gz` |
| Theme | `luci-theme-argon 2.4.3-r20250722` |
| Target hardware | Ryzen 5 5500U, 4 x Intel i226-V, UEFI, 256 GB SSD |
| Build date | 2026-06-16 |

## Validated Results

- Fixed the `__entries` LuCI crash caused by using Argon `1.8.3` with the OpenWrt 24.10 LuCI/ucode runtime.
- Passed QEMU/OVMF UEFI boot, LuCI login page, Simplified Chinese UI, and Argon asset validation.
- Booted successfully on the physical system; the offline-expanded ext4 root filesystem is approximately `234.6 GiB`.
- Passed sustained load testing with `amd-pstate-epp`, the `performance` governor, and the `performance` EPP preference.
- Fan control is handled by the motherboard BIOS/EC based on temperature. Linux exposed no standard `pwm*` or `fan*_input` control nodes.
- OpenClash, AdGuard Home, Docker/Dockerman, iStore, and monitoring packages are included. Major application services are not forced on by default.
- The physical deployment validated OpenClash fake-ip/TUN, loopback-only AdGuard Home DNS, dnsmasq forwarding, filtering, and sensor charts together. Runtime configuration is not included in this repository.

## Downloads

The primary firmware, checksums, and release notes are available from [GitHub Releases](https://github.com/LingXiying/openwrt-24.10.7-x86-64-ryzen-5500u/releases).

Verify downloads before writing a disk:

```sh
sha256sum -c sha256sums --ignore-missing
```

SHA256 of the compressed EFI image:

```text
1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310
```

## Documentation

- [Build process](docs/BUILD.en.md)
- [Disk writing, installation, and root filesystem expansion](docs/INSTALL.en.md)
- [Hardware, thermal behavior, and CPU policy](docs/HARDWARE.en.md)
- [OpenClash and AdGuard Home deployment operations](docs/DEPLOYMENT.en.md)
- [Troubleshooting](docs/TROUBLESHOOTING.en.md)
- [Release notes](docs/RELEASE-NOTES.en.md)
- [Security](SECURITY.md)
- [Third-party projects and licenses](THIRD_PARTY_NOTICES.md)

## Quick Installation

1. Download the EFI `.img.gz` and `sha256sums`.
2. Boot an Ubuntu Live environment and use `lsblk` to identify the target SSD.
3. Write the raw image to the entire disk, then run `sync`.
4. Boot the system in UEFI mode and access LuCI from the LAN side.
5. Immediately change the initial password, install an SSH public key, and disable SSH password authentication.
6. If the root partition did not grow automatically, boot Ubuntu Live again and follow the offline `e2fsck` and `resize2fs` procedure.

See [INSTALL.en.md](docs/INSTALL.en.md) for the complete commands and safety checks.

## Security and Redaction

This repository contains no real passwords, SSH private keys, tokens, subscriptions, proxy nodes, MAC addresses, disk serial numbers, current device management ports, or local absolute paths. Operational documentation uses placeholders such as `<ROUTER_LAN_IP>`, `<SSH_PORT>`, and `<TARGET_DISK>`. Only the release notes disclose the firmware defaults that users must know to initialize the image: its default LAN address, port, and initial credential.

The image contains a temporary weak credential intended only for first-time setup on a trusted LAN. Do not connect it to an untrusted network before changing the password and restricting management access.

## Reproducibility Boundary

The repository preserves the OpenWrt commit, feed commits, key Argon/OpenClash versions, diffconfig, package manifest, profiles, and all release checksums. OpenWrt's standard build artifacts did not preserve the original Git commits for every third-party LuCI application, so this project does not claim bit-for-bit rebuilds without the original build tree. The functional configuration can be reproduced, and published binaries can be authenticated with the release checksums.

## License

Original documentation and helper scripts in this repository use the [MIT License](LICENSE). OpenWrt firmware and bundled third-party components remain under their respective upstream licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
