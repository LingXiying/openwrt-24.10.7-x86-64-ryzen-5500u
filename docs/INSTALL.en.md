# Disk Writing, Installation, and Root Filesystem Expansion

English | [简体中文](INSTALL.zh-CN.md)

## 1. Risk Warning

`dd`, `parted`, `e2fsck`, and `resize2fs` operate directly on disks. Selecting the wrong disk will destroy another operating system or data. Run these commands only from Ubuntu Live and only after verifying the device model, size, and mount state.

Placeholders used below:

```text
<TARGET_DISK>       Whole target disk, for example /dev/nvme0n1
<ROOT_PARTITION>    Root partition, for example /dev/nvme0n1p2
<IMAGE_GZ>          Downloaded compressed EFI image
```

## 2. Prepare Ubuntu Live

1. Put an Ubuntu Desktop/Lite ISO on the Ventoy data partition.
2. Boot Ubuntu Live from Ventoy; do not install Ubuntu.
3. Open a terminal:

```sh
sudo -i
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS
```

Distinguish the Ventoy USB drive from the target SSD using model and capacity. Do not guess based only on `/dev/sda` or `/dev/nvme0n1`.

## 3. Verify the Firmware

```sh
cd /path/to/Ventoy/image-directory
sha256sum openwrt-x86-64-generic-ext4-combined-efi.img.gz
```

Expected value:

```text
1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310
```

## 4. Write the SSD

Set and print the target before continuing:

```sh
TARGET_DISK=/dev/nvme0n1
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS "$TARGET_DISK"
```

Unmount any auto-mounted target partitions:

```sh
umount "${TARGET_DISK}"p* 2>/dev/null || true
```

### 4.1 Optional Full-Disk Zero Fill

A full zero fill is not required to install OpenWrt. It was performed during this deployment to remove the previous NTFS layout completely. It writes the entire SSD, takes time, and adds device writes.

```sh
dd if=/dev/zero of="$TARGET_DISK" bs=16M status=progress oflag=direct conv=fsync
sync
```

### 4.2 Write the Compressed Image

```sh
gzip -dc openwrt-x86-64-generic-ext4-combined-efi.img.gz \
  | dd of="$TARGET_DISK" bs=16M status=progress oflag=direct conv=fsync
sync
partprobe "$TARGET_DISK" || true
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,MOUNTPOINTS "$TARGET_DISK"
```

Remove the Ventoy USB drive and boot the internal NVMe SSD in UEFI mode.

## 5. First Boot

1. Connect only to a trusted LAN.
2. Confirm the physical port mapping for `eth0-eth3` in your topology.
3. Open `http://<ROUTER_LAN_IP>/cgi-bin/luci/`.
4. Immediately change the root password and install an SSH public key.
5. Confirm that LuCI and SSH are unreachable from WAN.

SSH example:

```sh
ssh -i /path/to/private-key -p <SSH_PORT> root@<ROUTER_LAN_IP>
```

## 6. Why the Root Filesystem Starts Near 4 GB

The build uses `CONFIG_TARGET_ROOTFS_PARTSIZE=4096`, so the image initially contains an approximately 4 GB ext4 root partition. On the tested hardware the automatic script saw the source as `/dev/root` and safely skipped because it could not infer the underlying NVMe partition.

An online `resize2fs` attempt partially grew the filesystem to roughly 6 GB before failing with:

```text
resize2fs: Invalid argument While checking for on-line resizing support
reserve_backup_gdb: reserved block 256 not at offset 255
```

The final expansion was therefore performed offline from Ubuntu Live.

## 7. Offline Expansion from Ubuntu Live

Boot Ubuntu Live again:

```sh
sudo -i
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS
```

Set and verify the target:

```sh
TARGET_DISK=/dev/nvme0n1
ROOT_PARTITION=/dev/nvme0n1p2
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,MOUNTPOINTS "$TARGET_DISK"
```

Unmount the root partition:

```sh
umount "$ROOT_PARTITION" 2>/dev/null || true
```

Inspect GPT and free space:

```sh
parted "$TARGET_DISK" unit s print free
```

If `parted` reports that the backup GPT is not at the end of the disk, choose `Fix`. Expand partition 2 to the end:

```sh
parted -s "$TARGET_DISK" resizepart 2 100%
partprobe "$TARGET_DISK"
udevadm settle
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$TARGET_DISK"
```

Check ext4 before resizing:

```sh
e2fsck -f -y "$ROOT_PARTITION"
```

Grow the filesystem:

```sh
resize2fs "$ROOT_PARTITION"
```

Check it again. If the first pass prints `FILE SYSTEM WAS MODIFIED`, repeat until a pass completes without that message:

```sh
e2fsck -f -y "$ROOT_PARTITION"
e2fsck -f -y "$ROOT_PARTITION"
```

Verify the block count and partition capacity:

```sh
tune2fs -l "$ROOT_PARTITION" | grep -E 'Block count|Block size'
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$TARGET_DISK"
sync
reboot
```

Result for the tested nominal 256 GB SSD:

```text
Block count: 62510609
Block size:  4096
OpenWrt /:   234.6 GiB total, 234.2 GiB available at verification time
```

## 8. Verify After Boot

```sh
df -hT /
block info /dev/nvme0n1p2
```

`/dev/root` should be ext4 and its total size should be close to the SSD's actual GiB capacity.
