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

本项目发布镜像在 GZip 数据后保留了 532 字节的 OpenWrt 签名元数据，因此 `gzip` 和 7-Zip 会报告 payload 末尾仍有数据。只有在原始 `.img.gz` 的 SHA256 与发布值完全一致时，才可将该警告视为可接受；不要裁剪尾部签名。校验不匹配时必须重新下载。

## SSH 连接排查

```sh
/etc/init.d/dropbear status
logread | grep -i dropbear
uci show dropbear
ss -lntp | grep dropbear
```

请确认连接的是 LAN 侧 `<ROUTER_LAN_IP>:<SSH_PORT>`，并确认新公钥已追加到 `/etc/dropbear/authorized_keys`。删除旧公钥前，必须先在第二个终端验证新密钥可登录。

## 温度图表显示空白或损坏图标

先运行 `sensors` 并检查 `/sys/class/hwmon/`。如果 `k10temp` 和 `nvme` 有值，但 LuCI Statistics 的“温感”异常，应启用 collectd `sensors` 插件；在没有 thermal zone 时禁用 `thermal` 插件。

## OpenClash 修改后运行配置没有变化

`/etc/openclash/config/<CONFIG_NAME>.yaml` 是源配置，核心实际加载的是 OpenClash 生成的 `/etc/openclash/<CONFIG_NAME>.yaml`。保存后应应用或重启，再检查运行文件。不要把运行文件提交到仓库，其中可能包含认证和节点信息。

## `stun` 是否应改为 `utun`

不应修改。`fake-ip-filter` 中的 `stun` 匹配 WebRTC/NAT 穿透域名；`utun` 是 TUN 设备名，两者没有对应关系。

## AdGuard Home 导致应用、图标或更新失效

不要启用整个过滤器目录。先在查询日志中找到命中的列表和域名，禁用过于激进的列表，或添加精确白名单。不要因为一个 CDN 被误杀就放行整个父域。

如日志反复出现 `upstream_type=bootstrap` 超时，替换不可达的 bootstrap 解析器。AdGuard Home 仅监听回环且请求由本机汇总时，速率限制可设为 `0`；直接服务 LAN 或不可信网络时应保留非零限制。

## OpenClash 版本检查出现 SSL EOF

启动时偶发的 `/tmp/openclash_last_version` 或 `/tmp/clash_last_version` 下载失败不代表核心停止。先确认服务和代理正常，再手工运行版本检测脚本。若手工运行成功，可视为临时网络错误；持续失败再检查系统时间、CA、DNS 和 GitHub/CDN 连通性。
