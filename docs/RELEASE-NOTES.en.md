# Release Notes

English | [简体中文](RELEASE-NOTES.zh-CN.md)

## v24.10.7-5500u-20260616

This is an OpenWrt 24.10.7 ext4 combined EFI build for a Ryzen 5 5500U x86-64 mini PC with four 2.5 GbE ports.

### Release Assets

| File | Purpose | SHA256 |
| --- | --- | --- |
| `openwrt-x86-64-generic-ext4-combined-efi.img.gz` | Primary UEFI physical installation image | `1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310` |
| `sha256sums` | OpenWrt-generated artifact checksums | See file |
| `openwrt-x86-64-generic.manifest` | Complete package/version list | See `sha256sums` |
| `config.buildinfo` | Final diffconfig | See `sha256sums` |
| `feeds.buildinfo` | Feed commits | See `sha256sums` |

### Highlights

- Official OpenWrt `v24.10.7`, Linux `6.6.141`.
- ext4 combined EFI with a 4096 MB build-time root filesystem.
- Simplified Chinese LuCI.
- Argon `2.4.3-r20250722` with the Haiibo-style background.
- OpenClash `0.47.097` with a bundled Mihomo Meta alpha core.
- AdGuard Home, Docker/Dockerman, and iStore.
- collectd/Statistics, vnStat, nlbwmon, and CPU status monitoring.
- Intel i226-V `igc`, WireGuard, SQM, mwan3, UPnP, and DDNS.
- ext4, parted, e2fsprogs, and `resize2fs` tools.

### Default Access

These are public defaults embedded in the release image, not credentials currently used by the maintainer's device:

```text
LAN:      172.16.1.2/24
LuCI:     http://172.16.1.2/cgi-bin/luci/
User:     root
Password: root
SSH:      TCP 22, LAN side
```

`root/root` is only for first-time setup on a trusted LAN. Immediately change it, install an SSH public key, and disable SSH password authentication.

### Theme Fix

Argon 1.8.3 triggers the `__entries` template failure under OpenWrt 24.10 LuCI/ucode. This release uses Argon 2.4.3 ucode templates and passed QEMU page rendering and static asset validation.

### OpenClash Core

```text
Version: Mihomo Meta alpha-g8f2d84f linux amd64 with go1.26.3
SHA256: fcd078f62853c356d2351d98d16392124a48e23817e1d0b4bd6332057ec88e32
```

No user subscription, proxy nodes, or account data are included.

### Validated

- QEMU/OVMF UEFI boot.
- LuCI login page, Simplified Chinese UI, and Argon rendering.
- Background image SHA256.
- Physical UEFI boot and NVMe installation.
- Offline ext4 expansion to approximately 234.6 GiB from Ubuntu Live.
- Sustained `amd-pstate-epp` performance policy test.
- Integrated post-deployment validation of OpenClash fake-ip/TUN, loopback AdGuard Home DNS, dnsmasq forwarding, and sensor charts.

### Known Limitations

- First-boot expansion safely skipped on the tested hardware because the root source appeared as `/dev/root`; use the documented offline expansion procedure.
- Intel i226-V physical port order can differ between boards and BIOS versions; validate it on site.
- The BIOS/EC controls the fan; OpenWrt exposes no standard PWM/RPM nodes on this unit.
- The repository's persistent CPU performance service is a post-install option and is not enabled in the release image by default.
- OpenClash generates a runtime configuration that can differ from its source file. Inspect it after applying changes, but never publish it.
- Public Internet and proxy tests are constrained by the upstream service, Wi-Fi, mirrors, and proxy exits and do not establish the Ryzen 5 5500U forwarding limit.
