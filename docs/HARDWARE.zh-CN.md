# 硬件、温控和 CPU 性能策略

[English](HARDWARE.en.md) | 简体中文

## 测试平台

| 项目 | 实测信息 |
| --- | --- |
| 主机 | ChangWang/CWWK `CW56-58` 类 x86 小主机 |
| CPU | AMD Ryzen 5 5500U，6 核 12 线程 |
| CPU 频率驱动 | `amd-pstate-epp` |
| 网卡 | 4 x Intel i226-V 2.5 GbE，内核驱动 `igc` |
| SSD | Intel 256 GB 级 NVMe，Linux 显示约 238.5 GiB |
| 启动 | UEFI |
| OpenWrt | 24.10.7，Linux 6.6.141 |

硬件版本、BIOS 和散热设计会影响结果，下述数值是实测记录，不是对所有 5500U 小主机的保证。

## 传感器与风扇控制

OpenWrt 中识别到：

- `k10temp`：CPU `Tctl` 温度。
- `nvme`：SSD Composite 温度。

LuCI Statistics 应使用 collectd `sensors` 插件读取这些 hwmon 传感器。本机没有可用 thermal zone 时，`thermal` 插件会产生空图或损坏图标；此时应禁用 `thermal`，保留 `sensors`。

未发现标准 Linux hwmon 风扇控制节点：

```text
fan*_input: absent
pwm*:       absent
```

这表明当前内核不能直接读取风扇 RPM，也不能通过标准 PWM 接口设速。实测表明风扇由主板 BIOS/EC 按温度和滞回曲线自动控制，而不是根据 CPU 负载百分比直接开关。

## 网络链路验证

测试机的上游链路协商为 1 GbE，全双工；LAN 链路协商为 2.5 GbE，全双工。不同主板和接线可能改变接口编号，应使用 `ethtool` 现场确认，不要仅凭 `eth0`/`eth1` 名称判断物理端口。

公网测速受上游宽带、镜像站、Wi-Fi 和代理出口影响，不能单独证明 5500U 的转发上限。严格测试应在 WAN/LAN 两侧使用 `iperf3`，并分别测试纯转发、OpenClash `DIRECT` 和代理路径。

## 负载与温控观察

### 短时负载

- CPU 温度从约 41 C 快速上升到约 70 C。
- 风扇启动后，随着负载结束和温度回落很快停转。
- 这解释了“开机或短压测只转一下”的现象。

### 持续负载

- 风扇在 CPU 约 68-70 C 附近开始工作。
- 运行期间风扇保持转动且会变速。
- CPU 峰值约 `74.1 C`。
- 稳态 CPU 温度约 `59-60 C`。
- NVMe 峰值约 `53.9 C`。
- 负载结束后，风扇在 CPU 降至约 45-50 C 区间后停转。

结论：在当前机箱、散热器和风扇条件下，`performance` 模式的持续负载温度可控，BIOS/EC 风扇策略能够稳定介入。

## CPU 策略

可用 governor：

```text
performance
powersave
```

`amd-pstate-epp` 还提供 EPP 偏好：

```text
default performance balance_performance balance_power power
```

### 极致性能

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo performance > "$p/scaling_governor"
  echo performance > "$p/energy_performance_preference" 2>/dev/null || true
done
```

### 平衡，仍优先性能

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo powersave > "$p/scaling_governor"
  echo balance_performance > "$p/energy_performance_preference" 2>/dev/null || true
done
```

### 节能/安静

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo powersave > "$p/scaling_governor"
  echo power > "$p/energy_performance_preference" 2>/dev/null || true
done
```

仓库中的 [`scripts/set-cpu-policy.sh`](../scripts/set-cpu-policy.sh) 封装了上述三种模式。

## 持久化 performance 模式

将 [`scripts/cpufreq-performance.init`](../scripts/cpufreq-performance.init) 复制到 OpenWrt：

```sh
install -m 0755 cpufreq-performance.init /etc/init.d/cpufreq-performance
/etc/init.d/cpufreq-performance enable
/etc/init.d/cpufreq-performance start
```

验证：

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  printf '%s governor=' "$p"
  cat "$p/scaling_governor"
  printf '%s epp=' "$p"
  cat "$p/energy_performance_preference" 2>/dev/null || true
done
```

恢复为非持久模式：

```sh
/etc/init.d/cpufreq-performance disable
/etc/init.d/cpufreq-performance stop
/path/to/set-cpu-policy.sh balanced
```

## 选择建议

- 路由、防火墙、VPN 和多个容器经常并行，且风扇噪音不是主要约束：使用 `performance`。
- 大多数时间负载较低，希望降低待机功耗和风扇介入频率：使用 `balanced`。
- 无论使用哪种模式，都应保留温度监控，并在更换硬件、BIOS 或散热件后重新压测。
