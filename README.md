# OpenWrt 24.10.7 for Ryzen 5 5500U x86-64

[English](README.en.md) | 简体中文

这是一份面向 AMD Ryzen 5 5500U 四口 2.5G 小主机的 OpenWrt x86-64 构建、安装与验证记录。固件以官方 OpenWrt `v24.10.7` 为基线，使用兼容 LuCI/ucode 的 Argon `2.4.3` 主题，并完成了 QEMU 和 Ryzen 5 5500U 物理机验证。

> 这不是 OpenWrt、Haiibo、Argon 或 OpenClash 的官方发行版。写盘和分区命令具有破坏性，必须先确认目标磁盘。

![Argon background](assets/argon-bg1.jpg)

## 构建概览

| 项目 | 值 |
| --- | --- |
| OpenWrt | `24.10.7` / `r29197-ab4c7d6af7` |
| 源码提交 | `b40dfac0a31695596f7c1f5f1519302ca8237f6e` |
| Linux | `6.6.141` |
| Target | `x86/64` |
| Profile | `generic` |
| 根文件系统 | ext4，构建时 4096 MB |
| 首选镜像 | `openwrt-x86-64-generic-ext4-combined-efi.img.gz` |
| 主题 | `luci-theme-argon 2.4.3-r20250722` |
| 目标硬件 | Ryzen 5 5500U，4 x Intel i226-V，UEFI，256 GB SSD |
| 构建日期 | 2026-06-16 |

## 关键结果

- 修复 Argon `1.8.3` 与 OpenWrt 24.10 LuCI/ucode 不兼容导致的 `__entries` 崩溃。
- QEMU/OVMF UEFI 启动、LuCI 登录页、中文界面和 Argon 静态资源验证通过。
- 物理机安装成功，SSD ext4 根分区离线扩展后约为 `234.6 GiB`。
- `amd-pstate-epp` 在 `performance` governor/EPP 下通过持续负载测试。
- 风扇由主板 BIOS/EC 根据温度控制；Linux 下未发现标准 `pwm*` 或 `fan*_input` 控制节点。
- OpenClash、AdGuard Home、Docker/Dockerman、iStore 与监控组件已编入镜像，默认不强制启用主要应用服务。
- 已在物理机上验证 OpenClash fake-ip/TUN、AdGuard Home 回环 DNS、dnsmasq 转发、过滤规则和传感器图表的组合部署；运行配置不包含在仓库中。

## 下载

主固件、SHA256 和发布说明位于 [GitHub Releases](https://github.com/LingXiying/openwrt-24.10.7-x86-64-ryzen-5500u/releases)。

下载后必须校验：

```sh
sha256sum -c sha256sums --ignore-missing
```

EFI 压缩镜像的 SHA256：

```text
1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310
```

## 文档

- [构建过程](docs/BUILD.zh-CN.md)
- [写盘、安装与根分区扩展](docs/INSTALL.zh-CN.md)
- [硬件、温控和 CPU 性能策略](docs/HARDWARE.zh-CN.md)
- [OpenClash 与 AdGuard Home 部署运维](docs/DEPLOYMENT.zh-CN.md)
- [故障排查](docs/TROUBLESHOOTING.zh-CN.md)
- [发布说明](docs/RELEASE-NOTES.zh-CN.md)
- [安全说明](SECURITY.md)
- [第三方项目与许可证](THIRD_PARTY_NOTICES.md)

## 快速安装

1. 下载 EFI `.img.gz` 和 `sha256sums`。
2. 在 Ubuntu Live 中用 `lsblk` 确认目标 SSD。
3. 将镜像原始写入整块磁盘，然后 `sync`。
4. 以 UEFI 启动，从 LAN 侧访问 LuCI。
5. 立即修改初始密码，部署 SSH 公钥，关闭 SSH 密码登录。
6. 如根分区未自动扩展，按安装文档从 Ubuntu Live 离线执行 `e2fsck` 和 `resize2fs`。

完整命令与安全检查见 [INSTALL.zh-CN.md](docs/INSTALL.zh-CN.md)。

## 安全与脱敏

仓库不包含真实密码、SSH 私钥、Token、订阅地址、代理节点、MAC、磁盘序列号、当前设备管理端口或本机绝对路径。操作文档统一使用 `<ROUTER_LAN_IP>`、`<SSH_PORT>`、`<TARGET_DISK>` 等占位符；仅发布说明会公开使用者启动镜像所必须知道的固件默认 LAN 地址、端口和初始凭据。

发布镜像包含仅用于首次局域网初始化的临时弱口令。请勿在未改密或未限制管理面的情况下连接不可信网络。

## 可复现性边界

仓库保存了 OpenWrt 提交、feeds 提交、Argon/OpenClash 关键版本、diffconfig、manifest、profiles 和所有发布校验值。某些第三方 LuCI 应用的原始 Git 提交未被 OpenWrt 默认产物记录，因此本项目不声称可以在没有原始构建树的情况下实现比特级重现。可以重现功能配置，也可以用 Release 中的 SHA256 校验已发布二进制。

## 许可证

本仓库原创文档和辅助脚本使用 [MIT License](LICENSE)。OpenWrt 固件与第三方组件继续适用各自的上游许可证，详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
