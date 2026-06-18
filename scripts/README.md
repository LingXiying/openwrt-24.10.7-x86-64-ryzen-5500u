# Helper Scripts / 辅助脚本

| Script | Purpose |
| --- | --- |
| `prepare-core-sources.sh` | Pin Argon, Argon config, OpenClash, and the verified background in an OpenWrt source tree. |
| `verify-release.sh` | Verify the compressed EFI image and release checksum files. |
| `expand-rootfs-offline.sh` | Destructive, confirmation-gated offline root partition expansion from Ubuntu Live. |
| `set-cpu-policy.sh` | Switch OpenWrt between `performance`, `balanced`, and `power` CPU policies. |
| `cpufreq-performance.init` | Optional OpenWrt init service that persists the performance policy. |
| `audit-public-repo.py` | Check bilingual document pairs, local Markdown links, and common sensitive-data patterns before publishing. |

Run shell scripts as documented. Review every destructive command and identify the target disk before use.

请按文档运行脚本。使用离线扩容脚本前，必须人工核对目标磁盘。
