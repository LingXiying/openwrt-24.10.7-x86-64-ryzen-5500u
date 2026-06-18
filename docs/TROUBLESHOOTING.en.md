# Troubleshooting

English | [简体中文](TROUBLESHOOTING.zh-CN.md)

## Argon Produces a Red LuCI Error Page

Symptom:

```text
Failed to execute template 'themes/argon/header'
attempt to index global '__entries' (a nil value)
```

Cause: legacy Argon 1.8.3 Lua templates call dispatcher APIs incompatible with the OpenWrt 24.10 LuCI/ucode runtime.

Temporary recovery for an already broken image:

```sh
uci set luci.main.mediaurlbase='/luci-static/bootstrap'
uci commit luci
rm -rf /tmp/luci-* /tmp/luci-indexcache /tmp/luci-modulecache
/etc/init.d/uhttpd restart
```

Permanent fix: rebuild with Argon 2.4.3 ucode templates. Replacing only the background or CSS does not fix the dispatcher failure.

## Auto-Expansion Logs `/dev/root` as Unsupported

Symptom:

```text
root source: /dev/root
unsupported root source, skipping
```

This is a safe skip and does not prevent boot. Use Ubuntu Live and follow [INSTALL.en.md](INSTALL.en.md) for an offline expansion.

## Online `resize2fs` Stops Near 6 GB

Symptom:

```text
resize2fs: Invalid argument While checking for on-line resizing support
reserve_backup_gdb: reserved block 256 not at offset 255
```

Do not repeatedly retry against the mounted `/`. Stop writes, boot Ubuntu Live, then run:

1. `umount`
2. `e2fsck -f -y`
3. `resize2fs`
4. Repeat `e2fsck` until it no longer prints `FILE SYSTEM WAS MODIFIED`

## Backup GPT Is Not at the End of the Disk

Combined images are smaller than the physical SSD. After writing one to a large disk, tools may report:

```text
The backup GPT table is not on the end of the device.
GPT PMBR size mismatch
```

After confirming the target disk, let `parted` repair the backup GPT, then expand partition 2.

## `e2fsck` Prints `FILE SYSTEM WAS MODIFIED`

The checker repaired bitmaps, inode size, or filesystem metadata. Do not boot immediately. Run `e2fsck -f -y` again and confirm the next pass completes without modifications.

## The Fan Starts and Quickly Stops

If CPU temperature drops rapidly, this can be normal BIOS/EC thermal hysteresis rather than a failed fan. Use a sustained load and observe `k10temp`; do not infer fan logic from a short CPU spike.

If the fan remains off while sustained load exceeds a safe temperature, stop the test immediately and inspect fan power, connector, BIOS, cooler contact, and installation.

## Fan RPM and PWM Are Unavailable

When `/sys/class/hwmon/` exposes no `fan*_input` or `pwm*` nodes, OpenWrt has no standard software fan-control channel. Do not write to unknown ACPI/EC registers; incorrect EC access can crash or damage hardware.

## gzip Reports Trailing Garbage

Some tools may print this while unpacking a combined image:

```text
decompression OK, trailing garbage ignored
```

This release image intentionally retains 532 bytes of OpenWrt signature metadata after the GZip payload, so `gzip` and 7-Zip report data after the payload. Treat the warning as acceptable only when the original `.img.gz` SHA256 exactly matches the release checksum, and do not strip the trailing signature. Redownload any file with a mismatched checksum.

## SSH Connection Checks

```sh
/etc/init.d/dropbear status
logread | grep -i dropbear
uci show dropbear
ss -lntp | grep dropbear
```

Connect to the LAN-side `<ROUTER_LAN_IP>:<SSH_PORT>` and ensure the new public key is present in `/etc/dropbear/authorized_keys`. Test the new key from a second terminal before deleting an old key.

## Temperature Charts Are Empty or Broken

Run `sensors` and inspect `/sys/class/hwmon/`. If `k10temp` and `nvme` report values but LuCI Statistics charts are broken, enable the collectd `sensors` plugin. Disable `thermal` when no thermal zone exists.

## OpenClash Changes Do Not Reach the Runtime File

`/etc/openclash/config/<CONFIG_NAME>.yaml` is the maintained source. The core loads the generated `/etc/openclash/<CONFIG_NAME>.yaml`. Apply or restart OpenClash after saving and inspect the runtime file. Never commit the runtime file because it may contain authentication and node data.

## Should `stun` Be Renamed to `utun`?

No. `stun` under `fake-ip-filter` matches WebRTC/NAT traversal domains. `utun` is the TUN device name; the two values are unrelated.

## AdGuard Home Breaks Applications, Icons, or Updates

Do not enable the complete filter catalog. Use the query log to identify the matching list and domain, disable aggressive lists, or add a narrow allow rule. Do not allow an entire parent domain because one CDN hostname was blocked.

Replace unreachable bootstrap resolvers when the log repeatedly reports `upstream_type=bootstrap` timeouts. A loopback-only AdGuard Home instance receiving locally aggregated requests can use a rate limit of `0`; retain a non-zero limit when serving LAN clients or untrusted networks directly.

## OpenClash Version Check Reports an SSL EOF

An occasional startup failure to download `/tmp/openclash_last_version` or `/tmp/clash_last_version` does not mean the core stopped. Confirm service and proxy health, then run the version scripts manually. A successful retry indicates a transient network error. Persistent failures require checking time, CA certificates, DNS, and GitHub/CDN reachability.
