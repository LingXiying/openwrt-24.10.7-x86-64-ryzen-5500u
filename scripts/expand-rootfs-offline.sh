#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root from Ubuntu Live: sudo $0 /dev/<target-disk>" >&2
  exit 1
fi

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /dev/<target-disk>" >&2
  exit 2
fi

disk=$(readlink -f "$1")
if [[ ! -b "$disk" || $(lsblk -dn -o TYPE "$disk") != disk ]]; then
  echo "Not a whole block device: $disk" >&2
  exit 1
fi

case "$disk" in
  /dev/nvme*n*|/dev/mmcblk*) root_partition="${disk}p2" ;;
  /dev/sd*|/dev/vd*) root_partition="${disk}2" ;;
  *)
    echo "Unsupported disk naming scheme: $disk" >&2
    exit 1
    ;;
esac

echo "WARNING: this will modify the partition table and ext4 filesystem."
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS "$disk"
printf 'Type the exact target disk path (%s) to continue: ' "$disk"
read -r confirmation
if [[ "$confirmation" != "$disk" ]]; then
  echo "Confirmation did not match; aborting." >&2
  exit 1
fi

if findmnt -rn -S "$root_partition" >/dev/null 2>&1; then
  echo "$root_partition is mounted. Unmount it before continuing." >&2
  exit 1
fi

if [[ ! -b "$root_partition" ]]; then
  echo "Expected root partition not found: $root_partition" >&2
  exit 1
fi

fs_type=$(blkid -s TYPE -o value "$root_partition" || true)
fs_label=$(blkid -s LABEL -o value "$root_partition" || true)
if [[ "$fs_type" != ext4 || "$fs_label" != rootfs ]]; then
  echo "Expected an ext4 partition labeled rootfs; found type=$fs_type label=$fs_label" >&2
  exit 1
fi

# Fix a relocated backup GPT after a small combined image is written to a large disk.
parted -s -f "$disk" print >/dev/null
parted -s "$disk" resizepart 2 100%
partprobe "$disk"
udevadm settle

run_fsck() {
  set +e
  e2fsck -f -y "$root_partition"
  rc=$?
  set -e
  if (( rc > 1 )); then
    echo "e2fsck failed with exit code $rc" >&2
    exit "$rc"
  fi
}

run_fsck
resize2fs "$root_partition"
run_fsck
run_fsck

tune2fs -l "$root_partition" | grep -E 'Block count|Block size'
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$disk"
sync
echo "Offline expansion completed. Review the output before rebooting."
