# 发布说明

[English](RELEASE-NOTES.en.md) | 简体中文

## v24.10.7-5500u-20260616

这是面向 Ryzen 5 5500U 四口 2.5G x86-64 小主机的 OpenWrt 24.10.7 ext4 combined EFI 构建。

### 发布资产

| 文件 | 用途 | SHA256 |
| --- | --- | --- |
| `openwrt-x86-64-generic-ext4-combined-efi.img.gz` | UEFI 物理机首选镜像 | `1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310` |
| `sha256sums` | OpenWrt 生成的产物校验表 | 见文件 |
| `openwrt-x86-64-generic.manifest` | 完整软件包与版本清单 | 见 `sha256sums` |
| `config.buildinfo` | 最终 diffconfig | 见 `sha256sums` |
| `feeds.buildinfo` | feeds 提交 | 见 `sha256sums` |

### 主要功能

- 官方 OpenWrt `v24.10.7`，Linux `6.6.141`。
- ext4 combined EFI，构建时 rootfs 4096 MB。
- LuCI 中文界面。
- Argon `2.4.3-r20250722` 及 Haiibo 风格背景。
- OpenClash `0.47.097` 和内置 Mihomo Meta alpha core。
- AdGuard Home、Docker/Dockerman、iStore。
- collectd/Statistics、vnStat、nlbwmon、CPU status 等监控组件。
- Intel i226-V `igc`、WireGuard、SQM、mwan3、UPnP、DDNS。
- ext4、parted、e2fsprogs 与 `resize2fs` 工具。

### 默认访问信息

以下是发布镜像的公开默认值，不是开发者当前设备的运行凭据：

```text
LAN:      172.16.1.2/24
LuCI:     http://172.16.1.2/cgi-bin/luci/
User:     root
Password: root
SSH:      TCP 22, LAN side
```

`root/root` 仅用于信任 LAN 上的首次初始化。首次登录后必须立即改密、部署 SSH 公钥并禁用 SSH 密码登录。

### 主题修复

旧版 Argon 1.8.3 在 OpenWrt 24.10 LuCI/ucode 上会触发 `__entries` 模板崩溃。本发布使用 Argon 2.4.3 ucode 模板，并通过 QEMU 页面渲染和静态资源验证。

### OpenClash core

```text
Version: Mihomo Meta alpha-g8f2d84f linux amd64 with go1.26.3
SHA256: fcd078f62853c356d2351d98d16392124a48e23817e1d0b4bd6332057ec88e32
```

镜像不包含用户订阅、代理节点或账号。

### 已验证

- QEMU/OVMF UEFI 启动。
- LuCI 登录页、中文界面与 Argon 渲染。
- 背景图 SHA256。
- 物理机 UEFI 启动和 NVMe 安装。
- Ubuntu Live 离线扩展 ext4 到约 234.6 GiB。
- `amd-pstate-epp` performance 策略持续负载测试。
- 物理部署后的 OpenClash fake-ip/TUN、AdGuard Home 回环 DNS、dnsmasq 转发与传感器图表组合验证。

### 已知限制

- 首次启动自动扩容在测试硬件上因根源显示为 `/dev/root` 而安全跳过，可按文档离线扩展。
- 不同主板/BIOS 的 Intel i226-V 物理网口顺序可能不同，必须现场验证。
- 风扇由 BIOS/EC 控制，OpenWrt 下无标准 PWM/RPM 节点。
- 仓库中的 CPU performance 持久化脚本是物理机安装后配置，不是本发布镜像的默认内容。
- OpenClash 运行配置由插件生成，可能与源配置不同；应用后应检查运行文件，但不得公开提交该文件。
- 公网和代理测速受上游宽带、Wi-Fi、镜像站与节点出口限制，不代表 5500U 的转发上限。
