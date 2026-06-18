# OpenClash and AdGuard Home Deployment Operations

English | [简体中文](DEPLOYMENT.zh-CN.md)

## Scope and Redaction

This document records the architecture and troubleshooting methods validated after physical deployment. It is not a production configuration to copy verbatim. Examples use placeholders such as `<ROUTER_LAN_IP>`, `<CLASH_DNS_PORT>`, `<ADGH_DNS_PORT>`, and `<CONFIG_NAME>`.

Never commit `/etc/openclash/*.yaml`, `/etc/AdGuardHome.yaml`, subscription files, proxy nodes, authentication data, query logs, support bundles, or complete configuration backups. They may contain passwords, subscription tokens, node addresses, client domains, and device identifiers.

## Validated DNS Path

The integrated deployment uses this logical path:

```text
LAN clients
  -> dnsmasq :53
  -> OpenClash DNS :<CLASH_DNS_PORT>
  -> AdGuard Home 127.0.0.1:<ADGH_DNS_PORT>
  -> external DNS/DoH upstreams
```

Constraints:

- dnsmasq forwards upstream requests only to OpenClash DNS.
- The OpenClash runtime `nameserver` points to the AdGuard Home loopback listener.
- AdGuard Home must use external resolvers and must not point back to OpenClash DNS, which would create a loop.
- Bind AdGuard Home DNS to loopback when only the local chain uses it. If LAN clients query it directly, bind to a LAN address and restrict access with the firewall.
- In OpenClash fake-ip mode, `198.18.0.0/16` answers for foreign domains are expected. Domains routed directly should resolve to real addresses according to the rules.

## OpenClash Configuration Boundary

OpenClash generates a runtime file from the maintained source configuration:

```text
/etc/openclash/config/<CONFIG_NAME>.yaml  # Maintained source configuration
/etc/openclash/<CONFIG_NAME>.yaml         # Generated runtime configuration
```

After saving the source file, apply or restart OpenClash and inspect the runtime file. OpenClash injects ports, DNS settings, controller authentication, and rules into the runtime file; do not maintain the generated file manually.

Health-check guidance:

- `proxy-providers[].interval` is the subscription refresh period and is normally measured in hours or days.
- `proxy-providers[].health-check.interval` is the node health-check period.
- A home x86 router can use `120-300` seconds. With many nodes and `lazy: false`, intervals below `60` seconds are usually counterproductive.
- `url-test` and `fallback` entries under `proxy-groups` may have independent intervals and must be checked separately.

`stun` entries under `fake-ip-filter` match STUN domains used by WebRTC and NAT traversal. They are unrelated to the `utun` TUN device name and must not be renamed to match it.

Controller and HTTP/SOCKS/mixed proxy ports should:

- Be reachable only from trusted LAN networks.
- Require a controller secret and proxy authentication.
- Be explicitly rejected by the WAN firewall.

## AdGuard Home Baseline

Start with a small, low-false-positive filter set:

- One general advertising/tracking list.
- One regional advertising list.
- A small number of dedicated malware, phishing, or fraud lists.

Do not enable the entire filter catalog. Abused-TLD, VPN/proxy blocking, and extreme aggregate lists can break legitimate applications, proxy nodes, update services, and CDNs. Investigate the query log first and add narrow domain allow rules instead of allowing a whole parent domain.

Choose the DNS rate limit according to the listener topology:

- When AdGuard Home listens only on loopback and dnsmasq/OpenClash aggregates all requests, `0` avoids applying one shared client limit to the entire LAN.
- When AdGuard Home serves LAN clients or an untrusted network directly, retain a non-zero limit and tune the whitelist and subnet prefix for the client population.

Configure at least two bootstrap resolvers that are reachable through the current WAN. Repeated `upstream_type=bootstrap` timeouts indicate that an unreachable resolver should be replaced, not that the timeout should simply be increased.

Set a finite query-log retention period and monitor file size. Never publish real query logs or filter caches.

## Temperature Charts

CPU and NVMe temperatures on the tested unit are collected by the collectd `sensors` plugin. The `thermal` plugin can produce empty charts or broken icons when the hardware exposes no thermal zones.

```sh
sensors
find /sys/class/hwmon -maxdepth 2 -type f -name 'temp*_input'
```

If LuCI Statistics temperature charts are broken, ensure `collectd-mod-sensors` is installed and enabled. Disable the `thermal` plugin when no valid thermal zone exists, and retain `sensors` only.

## Performance Validation

Verify negotiated links before interpreting public Internet speed tests as CPU limits:

```sh
ethtool <WAN_INTERFACE>
ethtool <LAN_INTERFACE>
ip -s link show <WAN_INTERFACE>
ip -s link show <LAN_INTERFACE>
```

Public mirrors, residential exits, and Wi-Fi can all be bottlenecks. For a strict forwarding benchmark, place an `iperf3` host on each side of the router and test plain forwarding, OpenClash `DIRECT`, and a proxy node separately. Low proxy throughput with normal direct throughput usually indicates a node or exit limit rather than a Ryzen 5 5500U performance problem.

## Validation Checklist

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

An occasional OpenClash startup version-check error such as `curl: (35) ... SSL ... EOF` does not imply a failed core. If services are running and manual runs of `/usr/share/openclash/clash_version.sh` and `openclash_version.sh` succeed, treat it as a transient network error. Persistent failures require checking time, CA certificates, DNS, and GitHub/CDN reachability.

After maintenance, remove temporary downloads, stale filter `.old` files, and meaningless logs. Keep only one clearly labeled rollback backup.
