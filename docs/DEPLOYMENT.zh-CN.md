# OpenClash 与 AdGuard Home 部署运维

[English](DEPLOYMENT.en.md) | 简体中文

## 适用范围与脱敏

本文记录物理机部署后验证有效的架构和排查方法，不是可直接复制的生产配置。示例只使用 `<ROUTER_LAN_IP>`、`<CLASH_DNS_PORT>`、`<ADGH_DNS_PORT>`、`<CONFIG_NAME>` 等占位符。

不要提交 `/etc/openclash/*.yaml`、`/etc/AdGuardHome.yaml`、订阅文件、代理节点、认证信息、查询日志、支持包或完整配置备份。它们可能包含密码、订阅 Token、节点地址、客户端域名和设备标识。

## 已验证的 DNS 链路

组合部署使用以下逻辑链路：

```text
LAN 客户端
  -> dnsmasq :53
  -> OpenClash DNS :<CLASH_DNS_PORT>
  -> AdGuard Home 127.0.0.1:<ADGH_DNS_PORT>
  -> 外部上游 DNS/DoH
```

关键约束：

- dnsmasq 只把上游请求交给 OpenClash DNS。
- OpenClash 的运行时 `nameserver` 指向 AdGuard Home 的回环监听地址。
- AdGuard Home 的上游必须是外部解析器，不能再指回 OpenClash DNS，否则会形成循环。
- 仅供本机链路使用时，AdGuard Home DNS 应绑定回环地址；如直接服务 LAN 客户端，应改为 LAN 地址并通过防火墙限制访问范围。
- OpenClash fake-ip 模式下，国外域名返回 `198.18.0.0/16` 地址是正常行为；国内直连域名应按规则返回真实地址。

## OpenClash 配置边界

OpenClash 会从源配置生成运行配置：

```text
/etc/openclash/config/<CONFIG_NAME>.yaml  # 用户维护的源配置
/etc/openclash/<CONFIG_NAME>.yaml         # OpenClash 生成并交给核心的运行配置
```

保存源配置后必须应用或重启 OpenClash，再检查运行配置。OpenClash 会在运行文件中注入端口、DNS、控制器认证和规则，不应长期手工修改生成文件。

节点健康检查建议：

- `proxy-providers[].interval` 是订阅更新周期，通常按小时或天设置。
- `proxy-providers[].health-check.interval` 才是节点健康检查周期。
- 家用 x86 路由器可使用 `120-300` 秒；节点很多且 `lazy: false` 时不建议低于 `60` 秒。
- `proxy-groups` 中的 `url-test`、`fallback` 还可以有独立的 `interval`，应分别检查。

`fake-ip-filter` 中的 `stun` 是 STUN 域名模式，用于 WebRTC/NAT 穿透；它与 TUN 设备名 `utun` 无关，不能互相替换。

控制器和 HTTP/SOCKS/mixed 代理端口应满足：

- 只允许可信 LAN 访问。
- 启用控制器密钥和代理认证。
- WAN 防火墙明确拒绝访问相关端口。

## AdGuard Home 基线

过滤器应从小规模、低误杀组合开始：

- 一个通用广告/跟踪列表。
- 一个适合所在区域的广告列表。
- 少量专用恶意软件、钓鱼或诈骗列表。

不要一次启用列表目录中的全部项目。反滥用顶级域、VPN/代理拦截和极端增强列表容易误伤正常应用、代理节点、更新服务和 CDN。出现异常时先查查询日志，添加精确域名白名单，不要放行整个父域。

DNS 速率限制的选择取决于监听方式：

- AdGuard Home 只监听回环地址，且所有请求由 dnsmasq/OpenClash 汇总时，可设为 `0`，避免整个 LAN 共用单一客户端限额。
- AdGuard Home 直接向 LAN 或不可信网络提供 DNS 时，应保留非零限额，并按客户端规模调整白名单和子网前缀。

Bootstrap DNS 至少配置两个在当前 WAN 上可达的解析器。日志持续出现 `upstream_type=bootstrap` 超时时，应替换不可达地址，而不是简单增加超时时间。

查询日志应设置有限保留期并监控文件大小。不要把真实查询日志或过滤器缓存提交到公开仓库。

## 温度图表

本机 CPU 与 NVMe 温度由 collectd `sensors` 插件采集。`thermal` 插件在未暴露 thermal zone 的硬件上可能生成空图或损坏图标。

```sh
sensors
find /sys/class/hwmon -maxdepth 2 -type f -name 'temp*_input'
```

如 LuCI Statistics 的温度页面异常，应确认 `collectd-mod-sensors` 已安装并启用；在没有有效 thermal zone 时禁用 `thermal` 插件，只保留 `sensors`。

## 性能验证

先确认链路协商，而不是直接用公网测速判断 CPU 性能：

```sh
ethtool <WAN_INTERFACE>
ethtool <LAN_INTERFACE>
ip -s link show <WAN_INTERFACE>
ip -s link show <LAN_INTERFACE>
```

公网镜像、住宅出口和 Wi-Fi 都可能成为瓶颈。严格测试转发能力时，在 WAN 侧和 LAN 侧分别放置一台 `iperf3` 主机；再分别测试纯直连、OpenClash `DIRECT` 和代理节点。代理测速低而直连正常，通常表示节点或出口受限，而不是 Ryzen 5 5500U 性能不足。

## 验证清单

```sh
/etc/init.d/openclash status
/etc/init.d/AdGuardHome status
/etc/init.d/dnsmasq status

AdGuardHome --check-config -c /etc/AdGuardHome.yaml
nslookup <DIRECT_TEST_DOMAIN> 127.0.0.1
nslookup <PROXY_TEST_DOMAIN> 127.0.0.1

logread -e openclash
tail -n 100 /tmp/openclash.log
tail -n 100 /tmp/AdGuardHome.log
```

OpenClash 启动时偶发的版本检查 `curl: (35) ... SSL ... EOF` 不等于核心故障。服务正常且手工重跑 `/usr/share/openclash/clash_version.sh` 和 `openclash_version.sh` 成功时，可视为临时网络错误；持续失败时再检查时间、CA、DNS 和 GitHub/CDN 连通性。

维护完成后删除临时下载、旧过滤器 `.old` 缓存和无意义日志，只保留一个明确标注的回滚备份。
