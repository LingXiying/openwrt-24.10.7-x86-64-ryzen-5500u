#!/bin/sh
set -eu

mode=${1:-}
case "$mode" in
  performance)
    governor=performance
    epp=performance
    ;;
  balanced)
    governor=powersave
    epp=balance_performance
    ;;
  power)
    governor=powersave
    epp=power
    ;;
  *)
    echo "Usage: $0 {performance|balanced|power}" >&2
    exit 2
    ;;
esac

found=0
for policy in /sys/devices/system/cpu/cpufreq/policy*; do
  [ -d "$policy" ] || continue
  found=1
  echo "$governor" > "$policy/scaling_governor"
  if [ -w "$policy/energy_performance_preference" ]; then
    echo "$epp" > "$policy/energy_performance_preference"
  fi
done

if [ "$found" -eq 0 ]; then
  echo "No cpufreq policy directories were found." >&2
  exit 1
fi

for policy in /sys/devices/system/cpu/cpufreq/policy*; do
  [ -d "$policy" ] || continue
  printf '%s governor=' "$policy"
  cat "$policy/scaling_governor"
  if [ -r "$policy/energy_performance_preference" ]; then
    printf '%s epp=' "$policy"
    cat "$policy/energy_performance_preference"
  fi
done
