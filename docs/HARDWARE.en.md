# Hardware, Thermal Behavior, and CPU Policy

English | [简体中文](HARDWARE.zh-CN.md)

## Test Platform

| Item | Observed configuration |
| --- | --- |
| System | ChangWang/CWWK `CW56-58`-class x86 mini PC |
| CPU | AMD Ryzen 5 5500U, 6 cores / 12 threads |
| CPU frequency driver | `amd-pstate-epp` |
| NICs | 4 x Intel i226-V 2.5 GbE using the `igc` driver |
| SSD | Intel 256 GB-class NVMe, approximately 238.5 GiB in Linux |
| Boot | UEFI |
| OpenWrt | 24.10.7, Linux 6.6.141 |

Hardware revision, BIOS, chassis, and cooling design affect the result. The values below are observations from the tested unit, not guarantees for every Ryzen 5 5500U mini PC.

## Sensors and Fan Control

OpenWrt exposed:

- `k10temp` for CPU `Tctl` temperature.
- `nvme` for SSD composite temperature.

LuCI Statistics should read these hwmon sensors through the collectd `sensors` plugin. When the unit exposes no usable thermal zone, the `thermal` plugin may produce empty charts or broken icons; disable `thermal` and keep `sensors` enabled.

No standard Linux fan-control nodes were present:

```text
fan*_input: absent
pwm*:       absent
```

The current kernel therefore cannot read fan RPM or set PWM through standard hwmon interfaces. Testing shows that the motherboard BIOS/EC controls the fan from temperature and hysteresis, rather than switching it directly from CPU load percentage.

## Network Link Validation

The tested upstream link negotiated at 1 GbE full duplex, while the LAN link negotiated at 2.5 GbE full duplex. Interface numbering can vary with board revision and cabling. Verify it with `ethtool` instead of assuming a physical port from the `eth0` or `eth1` name.

Public Internet tests are constrained by the upstream service, mirrors, Wi-Fi, and proxy exits and do not establish the Ryzen 5 5500U forwarding limit. A strict benchmark requires `iperf3` hosts on the WAN and LAN sides, with plain forwarding, OpenClash `DIRECT`, and proxy paths measured separately.

## Load and Thermal Observations

### Short Load

- CPU temperature rose quickly from about 41 C to about 70 C.
- The fan started, then stopped soon after load ended and temperature dropped.
- This explains why the fan may spin only briefly during boot or a short stress test.

### Sustained Load

- The fan started near 68-70 C CPU temperature.
- It remained active and varied speed during the sustained run.
- Peak CPU temperature: approximately `74.1 C`.
- Stabilized CPU temperature: approximately `59-60 C`.
- Peak NVMe temperature: approximately `53.9 C`.
- After load ended, the fan stopped after CPU temperature fell to roughly 45-50 C.

Conclusion: with the tested chassis, cooler, and fan, sustained `performance` mode remained thermally controlled and the BIOS/EC fan policy intervened consistently.

## CPU Policies

Available governors:

```text
performance
powersave
```

`amd-pstate-epp` preferences:

```text
default performance balance_performance balance_power power
```

### Maximum Performance

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo performance > "$p/scaling_governor"
  echo performance > "$p/energy_performance_preference" 2>/dev/null || true
done
```

### Balanced, Performance-Oriented

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo powersave > "$p/scaling_governor"
  echo balance_performance > "$p/energy_performance_preference" 2>/dev/null || true
done
```

### Power-Saving / Quiet

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo powersave > "$p/scaling_governor"
  echo power > "$p/energy_performance_preference" 2>/dev/null || true
done
```

[`scripts/set-cpu-policy.sh`](../scripts/set-cpu-policy.sh) wraps all three modes.

## Persist Performance Mode

Copy [`scripts/cpufreq-performance.init`](../scripts/cpufreq-performance.init) to OpenWrt:

```sh
install -m 0755 cpufreq-performance.init /etc/init.d/cpufreq-performance
/etc/init.d/cpufreq-performance enable
/etc/init.d/cpufreq-performance start
```

Verify:

```sh
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  printf '%s governor=' "$p"
  cat "$p/scaling_governor"
  printf '%s epp=' "$p"
  cat "$p/energy_performance_preference" 2>/dev/null || true
done
```

Disable persistence and return to balanced mode:

```sh
/etc/init.d/cpufreq-performance disable
/etc/init.d/cpufreq-performance stop
/path/to/set-cpu-policy.sh balanced
```

## Choosing a Policy

- Use `performance` for concurrent routing, firewall, VPN, and container workloads when fan noise is not the primary constraint.
- Use `balanced` when average load is low and reduced idle power and fan activity are preferred.
- Retain temperature monitoring for either mode and repeat load testing after changing BIOS, chassis, cooler, or fan hardware.
