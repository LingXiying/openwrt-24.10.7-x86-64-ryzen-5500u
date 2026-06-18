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

Treat it as acceptable only when the original `.img.gz` SHA256 exactly matches the release checksum. Redownload any file with a mismatched checksum.

## SSH Connection Checks

```sh
/etc/init.d/dropbear status
logread | grep -i dropbear
uci show dropbear
ss -lntp | grep dropbear
```

Connect to the LAN-side `<ROUTER_LAN_IP>:<SSH_PORT>` and ensure the new public key is present in `/etc/dropbear/authorized_keys`. Test the new key from a second terminal before deleting an old key.
