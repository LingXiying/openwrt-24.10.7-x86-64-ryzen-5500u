# 故障排查

[English](TROUBLESHOOTING.en.md) | 简体中文

## Argon 导致 LuCI 红色 Error 页

症状：

```text
Failed to execute template 'themes/argon/header'
attempt to index global '__entries' (a nil value)
```

原因：旧 Argon 1.8.3 Lua 模板调用了与 OpenWrt 24.10 LuCI/ucode 不兼容的 dispatcher API。

已损坏镜像的临时恢复：

```sh
uci set luci.main.mediaurlbase='/luci-static/bootstrap'
uci commit luci
rm -rf /tmp/luci-* /tmp/luci-indexcache /tmp/luci-modulecache
/etc/init.d/uhttpd restart
```

正式修复：重建固件并使用 Argon 2.4.3 的 ucode 模板。不要只替换背景图或 CSS，那不能修复 dispatcher 错误。

## 自动扩容日志显示 `/dev/root` 不支持

症状：

```text
root source: /dev/root
unsupported root source, skipping
```

这是安全跳过，不影响启动。请从 Ubuntu Live 启动，按 [INSTALL.zh-CN.md](INSTALL.zh-CN.md) 离线扩展。

## 在线 `resize2fs` 只扩到约 6 GB 后报错

症状：

```text
resize2fs: Invalid argument While checking for on-line resizing support
reserve_backup_gdb: reserved block 256 not at offset 255
```

不要在已挂载的 `/` 上反复尝试。停止写入，从 Ubuntu Live 执行：

1. `umount`
2. `e2fsck -f -y`
3. `resize2fs`
4. 再运行 `e2fsck`，直到不再显示 `FILE SYSTEM WAS MODIFIED`

## GPT 备份表不在磁盘末尾

combined 镜像只有固件初始大小，写入大 SSD 后可能出现：

```text
The backup GPT table is not on the end of the device.
GPT PMBR size mismatch
```

在确认目标磁盘正确后，让 `parted` 修复 GPT 备份表，然后再扩展第 2 分区。

## `e2fsck` 显示 `FILE SYSTEM WAS MODIFIED`

这表示检查工具修复了 bitmap、inode 大小或文件系统元数据。不要立即启动 OpenWrt；再运行一次 `e2fsck -f -y` 并确认不再修改。

## 风扇启动后很快停转

如 CPU 温度已快速回落，这可能是 BIOS/EC 温控滞回的正常行为，不代表风扇损坏。使用持续负载和 `k10temp` 观察温度曲线，不要用短时 CPU 峰值判断风扇逻辑。

如持续负载下超过安全温度仍不转，应立即停止测试，检查风扇供电、接口、BIOS 与散热器安装。

## 无法读取风扇 RPM 或修改 PWM

当 `/sys/class/hwmon/` 没有 `fan*_input` 或 `pwm*` 时，OpenWrt 不具备标准软件调速通道。不要向不明 ACPI/EC 寄存器写值；错误的 EC 操作可能导致死机或硬件损坏。

## gzip 提示 trailing garbage

某些工具解压 combined 镜像时可能显示：

```text
decompression OK, trailing garbage ignored
```

只有在原始 `.img.gz` 的 SHA256 与发布值完全一致时，才可将该警告视为可接受。校验不匹配时必须重新下载。

## SSH 连接排查

```sh
/etc/init.d/dropbear status
logread | grep -i dropbear
uci show dropbear
ss -lntp | grep dropbear
```

请确认连接的是 LAN 侧 `<ROUTER_LAN_IP>:<SSH_PORT>`，并确认新公钥已追加到 `/etc/dropbear/authorized_keys`。删除旧公钥前，必须先在第二个终端验证新密钥可登录。
