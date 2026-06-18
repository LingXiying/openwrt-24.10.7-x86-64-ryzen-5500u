# 写盘、安装与根分区扩展

[English](INSTALL.en.md) | 简体中文

## 1. 风险警告

`dd`、`parted`、`e2fsck` 和 `resize2fs` 会直接操作磁盘。选错磁盘会立即破坏其他系统或数据。以下命令必须在 Ubuntu Live 中执行，且只能在确认设备型号、容量和挂载状态后继续。

本文使用占位符：

```text
<TARGET_DISK>       目标整盘，例如 /dev/nvme0n1
<ROOT_PARTITION>    根分区，例如 /dev/nvme0n1p2
<IMAGE_GZ>          下载的 EFI 压缩镜像
```

## 2. 准备 Ubuntu Live

1. 将 Ubuntu Desktop/Lite ISO 放入 Ventoy 数据分区。
2. 从 Ventoy 启动 Ubuntu Live，不要安装 Ubuntu。
3. 打开终端：

```sh
sudo -i
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS
```

根据容量和型号区分 Ventoy U 盘与目标 SSD。不要只根据 `/dev/sda` 或 `/dev/nvme0n1` 猜测。

## 3. 校验固件

```sh
cd /path/to/Ventoy/image-directory
sha256sum openwrt-x86-64-generic-ext4-combined-efi.img.gz
```

期望值：

```text
1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310
```

## 4. 写入 SSD

先指定并重新显示目标：

```sh
TARGET_DISK=/dev/nvme0n1
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS "$TARGET_DISK"
```

卸载目标盘上可能自动挂载的分区：

```sh
umount "${TARGET_DISK}"p* 2>/dev/null || true
```

### 4.1 可选：全盘写零

全盘写零不是安装 OpenWrt 的必要步骤。本次实装为彻底清理原 NTFS 分区布局而执行了该步骤。这会写入整块 SSD，耗时且会产生额外写入量。

```sh
dd if=/dev/zero of="$TARGET_DISK" bs=16M status=progress oflag=direct conv=fsync
sync
```

### 4.2 写入压缩镜像

```sh
gzip -dc openwrt-x86-64-generic-ext4-combined-efi.img.gz \
  | dd of="$TARGET_DISK" bs=16M status=progress oflag=direct conv=fsync
sync
partprobe "$TARGET_DISK" || true
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,MOUNTPOINTS "$TARGET_DISK"
```

写盘完成后，移除 Ventoy U 盘，从内置 NVMe SSD 以 UEFI 模式启动。

## 5. 首次启动

1. 只连接信任的 LAN 网络。
2. 根据自己的实际拓扑确认物理网口与 `eth0-eth3` 的映射。
3. 访问 `http://<ROUTER_LAN_IP>/cgi-bin/luci/`。
4. 立即修改 root 密码并安装 SSH 公钥。
5. 验证 WAN 不能访问 LuCI/SSH。

SSH 连接示例：

```sh
ssh -i /path/to/private-key -p <SSH_PORT> root@<ROUTER_LAN_IP>
```

## 6. 根分区为什么只有约 4 GB

构建时 `CONFIG_TARGET_ROOTFS_PARTSIZE=4096`，因此镜像中的 ext4 根分区初始为约 4 GB。镜像中的自动脚本在本次物理机上将根源识别为 `/dev/root`，因无法推导真实 NVMe 分区而安全跳过。

在 OpenWrt 在线执行 `resize2fs` 只部分扩展到约 6 GB，随后报错：

```text
resize2fs: Invalid argument While checking for on-line resizing support
reserve_backup_gdb: reserved block 256 not at offset 255
```

因此最终采用 Ubuntu Live 离线检查和扩展。

## 7. Ubuntu Live 离线扩展

重新启动 Ubuntu Live，打开终端：

```sh
sudo -i
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,SERIAL,MOUNTPOINTS
```

设置目标，并再次人工确认：

```sh
TARGET_DISK=/dev/nvme0n1
ROOT_PARTITION=/dev/nvme0n1p2
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MODEL,MOUNTPOINTS "$TARGET_DISK"
```

卸载根分区：

```sh
umount "$ROOT_PARTITION" 2>/dev/null || true
```

检查 GPT 和剩余空间：

```sh
parted "$TARGET_DISK" unit s print free
```

如 `parted` 提示备份 GPT 不在磁盘末尾，选择 `Fix`。将第 2 分区扩到磁盘末尾：

```sh
parted -s "$TARGET_DISK" resizepart 2 100%
partprobe "$TARGET_DISK"
udevadm settle
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$TARGET_DISK"
```

先检查 ext4：

```sh
e2fsck -f -y "$ROOT_PARTITION"
```

扩展文件系统：

```sh
resize2fs "$ROOT_PARTITION"
```

再运行文件系统检查。如第一次显示 `FILE SYSTEM WAS MODIFIED`，重复执行，直到完成且不再显示该行：

```sh
e2fsck -f -y "$ROOT_PARTITION"
e2fsck -f -y "$ROOT_PARTITION"
```

核对块数和分区容量：

```sh
tune2fs -l "$ROOT_PARTITION" | grep -E 'Block count|Block size'
lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$TARGET_DISK"
sync
reboot
```

本次 256 GB 标称 SSD 的实际结果：

```text
Block count: 62510609
Block size:  4096
OpenWrt /:   234.6 GiB total, 234.2 GiB available at verification time
```

## 8. 启动后验证

```sh
df -hT /
block info /dev/nvme0n1p2
```

应看到 `/dev/root` 为 ext4，总容量接近 SSD 的实际 GiB 容量。
