# 构建过程

[English](BUILD.en.md) | 简体中文

## 1. 目标

为 Ryzen 5 5500U / x86-64 小主机构建官方 OpenWrt 24.10.7 ext4 combined EFI 镜像，并集成：

- LuCI 中文界面。
- Argon 2.4.3 及 Haiibo 风格背景。
- OpenClash + Mihomo Meta core。
- AdGuard Home、Docker/Dockerman、iStore。
- 图形监控、Intel i226-V 驱动、WireGuard、SQM、mwan3 等组件。
- ext4 分区工具和物理机安装后的根分区扩展能力。

## 2. 已锁定的源码

| 组件 | 版本/提交 |
| --- | --- |
| OpenWrt | tag `v24.10.7`, commit `b40dfac0a31695596f7c1f5f1519302ca8237f6e` |
| packages feed | `0c8f5f2ed91600b04ba639ef9c4c5ced3286cb3b` |
| LuCI feed | `3cf713a30bf456af74f9393096c2f7eb770b3ae2` |
| routing feed | `cd05be684e670095d20663d1c41766cf8b54de61` |
| telephony feed | `92892fa285360b8981f62bf4e0a097e6449e7e33` |
| Argon | tag `v2.4.3`, commit `adcd445a010da4de2bb7a5c4a32435dd87f9d4c0` |
| Argon config | commit `3e099a37c3f71d0de677f1b6b0f4bffd57d91dac` |
| OpenClash 0.47.097 | version commit `d1d9cadae951aea63c2002b353e20548a778e7dc` |
| Haiibo `bg1.jpg` | blob `695060e96e81debea52a1b42a64b6566789b1bd5` |

完整 feeds 信息位于 [`configs/feeds.buildinfo`](../configs/feeds.buildinfo)。

## 3. 构建主机

建议使用 Ubuntu 22.04/24.04 x86-64，普通用户执行构建，不要用 root 直接运行 `make`。建议准备至少 4 CPU、8 GB RAM 和 80 GB 可用空间。

Ubuntu 依赖示例：

```sh
sudo apt update
sudo apt install -y \
  build-essential clang flex bison g++ gawk gcc-multilib gettext \
  git libncurses-dev libssl-dev python3 python3-distutils rsync \
  unzip zlib1g-dev file wget curl jq subversion swig time xsltproc \
  zstd qemu-system-x86 ovmf
```

不同 Ubuntu 版本的包名可能有小幅差异，以 OpenWrt 官方构建系统文档为准：

https://openwrt.org/docs/guide-developer/toolchain/install-buildsystem

## 4. 准备 OpenWrt 树

```sh
export WORKDIR="$HOME/openwrt-build"
mkdir -p "$WORKDIR"
cd "$WORKDIR"

git clone https://github.com/openwrt/openwrt.git openwrt-24.10.7
cd openwrt-24.10.7
git checkout b40dfac0a31695596f7c1f5f1519302ca8237f6e

./scripts/feeds update -a
./scripts/feeds install -a
```

`feeds.buildinfo` 中的 commit 是最终构建产物记录的实际版本。如 feeds 分支后续变动，应在各 feed 仓库中 checkout 到表中的 commit，再执行 `feeds install`。

## 5. 替换 Argon 和 OpenClash

旧镜像使用 Argon 1.8.3，它在 OpenWrt 24.10 LuCI/ucode 上会调用旧 dispatcher API，使 LuCI 在请求分发阶段崩溃：

```text
Failed to execute template 'themes/argon/header'
/usr/lib/lua/luci/dispatcher.lua:68: attempt to index global '__entries' (a nil value)
```

修复方法是删除 feed 中的旧包，使用 Argon 2.4.3 的 ucode 模板：

```sh
mkdir -p package/custom
rm -rf package/feeds/luci/luci-theme-argon package/custom/luci-theme-argon
git clone https://github.com/jerrykuku/luci-theme-argon.git \
  package/custom/luci-theme-argon
git -C package/custom/luci-theme-argon checkout \
  adcd445a010da4de2bb7a5c4a32435dd87f9d4c0

rm -rf package/feeds/luci/luci-app-argon-config package/custom/luci-app-argon-config
git clone https://github.com/jerrykuku/luci-app-argon-config.git \
  package/custom/luci-app-argon-config
git -C package/custom/luci-app-argon-config checkout \
  3e099a37c3f71d0de677f1b6b0f4bffd57d91dac

git clone https://github.com/vernesong/OpenClash.git /tmp/OpenClash
git -C /tmp/OpenClash checkout d1d9cadae951aea63c2002b353e20548a778e7dc
rm -rf package/custom/luci-app-openclash
cp -a /tmp/OpenClash/luci-app-openclash package/custom/
```

覆盖背景：

```sh
curl -fL \
  https://raw.githubusercontent.com/haiibo/OpenWrt/main/images/bg1.jpg \
  -o package/custom/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg

echo '972e385fcf82c4dfebc0980aedd6edad599fea7e95d9e9be81a45ebefa518812  package/custom/luci-theme-argon/htdocs/luci-static/argon/img/bg1.jpg' \
  | sha256sum -c -
```

## 6. 配置

[`configs/config.buildinfo`](../configs/config.buildinfo) 是本次最终 diffconfig，包含目标、文件系统、包选择和 `CONFIG_TARGET_ROOTFS_PARTSIZE=4096`。

```sh
cp /path/to/repository/configs/config.buildinfo .config
make defconfig
make diffconfig
```

编译前应确认：

```sh
grep -E 'CONFIG_TARGET_x86_64=y|CONFIG_TARGET_ROOTFS_PARTSIZE=4096' .config
grep -E 'CONFIG_PACKAGE_luci-theme-argon=y|CONFIG_PACKAGE_luci-app-openclash=y' .config
```

本镜像还使用了第三方 LuCI 应用包。OpenWrt 标准 buildinfo 只保存包版本，不保存所有自定义包的原仓库 commit。因此，在没有原始构建树时，请以 [`configs/openwrt-x86-64-generic.manifest`](../configs/openwrt-x86-64-generic.manifest) 中的版本作为兼容性基准，而不要声称比特级可重现。

## 7. 编译

```sh
make download -j8
find dl -size -1024c -type f -print

make -j"$(nproc)" V=s 2>&1 | tee build.log
```

如并行编译失败，用单线程取得清晰错误：

```sh
make -j1 V=s
```

产物目录：

```text
bin/targets/x86/64/
```

## 8. 产物校验

```sh
cd bin/targets/x86/64
sha256sum -c sha256sums
gzip -t openwrt-x86-64-generic-ext4-combined-efi.img.gz
```

本次 EFI 压缩镜像的期望 SHA256：

```text
1f11116a30d6405d3feaa1ea98a0cdd7386ca8ba75ba46a5643f108581c6b310
```

## 9. QEMU/OVMF 验证

使用快照模式，避免修改最终镜像：

```sh
gzip -dk openwrt-x86-64-generic-ext4-combined-efi.img.gz

qemu-system-x86_64 \
  -machine q35,accel=kvm \
  -cpu host -smp 2 -m 2048 \
  -bios /usr/share/OVMF/OVMF_CODE.fd \
  -snapshot \
  -drive file=openwrt-x86-64-generic-ext4-combined-efi.img,format=raw,if=virtio \
  -nic user,model=e1000 \
  -nic user,model=e1000 \
  -nographic
```

验收点：

- UEFI 启动成功。
- `br-lan` 和 WAN/LAN 网卡逻辑正确。
- LuCI 登录页和仪表盘正常渲染。
- `/usr/share/ucode/luci/template/themes/argon/header.ut` 存在。
- 不存在旧 `/usr/lib/lua/luci/view/themes/argon/header.htm`。
- 页面中不出现 `Unhandled exception`、`__entries` 或 `Failed to execute template`。
- `/www/luci-static/argon/img/bg1.jpg` 的 SHA256 匹配。
- `/etc/openclash/core/clash_meta` 存在、可执行且可输出版本。

## 10. 实际验证结果

- QEMU 启动、SSH、LuCI、Argon 与背景校验通过。
- 物理机 UEFI 启动成功。
- 根文件系统在 Ubuntu Live 中离线扩展成功。
- `performance` CPU 策略在持续负载下通过温度和风扇稳定性验证。

详细包版本见 manifest，全部镜像校验值见 [`checksums/sha256sums`](../checksums/sha256sums)。
