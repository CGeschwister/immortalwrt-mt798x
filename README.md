> [!IMPORTANT]
> 本分支是 **`immortalwrt-25.12`**：最新 ImmortalWrt 25.12 + MTK 闭源 Wi-Fi 驱动，仅适用于 **小米 AX3000T V1（已硬改 512MB NAND + 512MB 内存，使用 hanwckf MTK U-Boot）**。
> 如果你的设备是原厂 256MB 或原厂 U-Boot，请不要刷本分支固件。

<img src="https://avatars.githubusercontent.com/u/53193414?s=200&v=4" alt="logo" width="200" height="200" align="right">

# Project ImmortalWrt（AX3000T 512MB 硬改 + MTK 闭源驱动）

ImmortalWrt 是 OpenWrt 的一个分支，移植了更多软件包、支持更多设备、针对中国大陆用户做了性能优化。本分支针对 AX3000T V1 硬改 512MB 内存 + 512MB NAND，把系统升级到 ImmortalWrt 25.12，同时保留 hanwckf 的 MTK 闭源 Wi-Fi 驱动（mt_wifi 7.6.7.3 + warp）。

默认登录地址：<http://192.168.1.1> 或 <http://immortalwrt.lan>，用户名 **`root`**，默认无密码（首次进入请立即设置密码）。

## 适用设备（刷机/编译前务必确认）

| 项目 | 要求 |
| --- | --- |
| 设备 | 小米 AX3000T **V1**（MT7981B） |
| 内存 | 已硬改 **512MB 内存** |
| 闪存 | 已硬改 **512MB NAND 闪存** |
| Bootloader | **hanwckf 的 MTK U-Boot**，设备配置 `xiaomi_mi-router-ax3000t-mtkuboot` |
| 系统 | ImmortalWrt 25.12-SNAPSHOT，Linux 6.12.122 |
| 无线驱动 | MTK 闭源 Wi-Fi（`kmod-mt_wifi` 7.6.7.3、`kmod-warp`、`kmod-conninfra`） |
| 硬件加速 | `kmod-mediatek_hnat` + `luci-app-turboacc-mtk`（TurboACC 中的 MediaTek HNAT） |

本分支已修改好的源码配置：

- `target/linux/mediatek/dts/mt7981b-xiaomi-mi-router-ax3000t.dtsi`：增加 512MB 内存节点；
- `target/linux/mediatek/dts-ext/mt7981b-xiaomi-mi-router-ax3000t-mtkuboot.dts`：UBI 分区 `0x600000 + 0x1ea00000`（约 490MB）；
- `target/linux/mediatek/image/filogic-ext.mk`：mtkuboot 镜像大小 `501760k`。

## Development / 编译环境

To build your own firmware you need a GNU/Linux, BSD or MacOSX system (case sensitive filesystem required). Cygwin is unsupported because of the lack of a case sensitive file system.

### Requirements

推荐 Ubuntu 22.04 / 24.04 x86_64，至少 4 核 CPU、8GB 内存、30GB 可用磁盘空间，并能访问 GitHub。普通用户操作，不要用 root 直接编译。

#### Method 1：与 `openwrt-21.02` 分支教程相同的 APT 依赖安装

```bash
sudo apt update -y
sudo apt full-upgrade -y
sudo apt install -y ack antlr3 asciidoc autoconf automake autopoint binutils bison build-essential \
  bzip2 ccache clang clangd cmake cpio curl device-tree-compiler ecj fastjar flex gawk gettext gcc-multilib \
  g++-multilib git gperf haveged help2man intltool lib32gcc-s1 libc6-dev-i386 libelf-dev libglib2.0-dev \
  libgmp3-dev libltdl-dev libmpc-dev libmpfr-dev libncurses5-dev libncursesw5 libncursesw5-dev libreadline-dev \
  libssl-dev libtool lld lldb lrzsz mkisofs msmtp nano ninja-build p7zip p7zip-full patch pkgconf python2.7 \
  python3 python3-pip python3-ply python3-docutils qemu-utils re2c rsync scons squashfs-tools subversion swig \
  texinfo uglifyjs upx-ucl unzip vim wget xmlto xxd zlib1g-dev
```

#### Method 2：ImmortalWrt 官方一键依赖脚本

```bash
sudo bash -c 'bash <(curl -sL https://build-scripts.immortalwrt.eu.org/init_build_environment.sh)'
```

#### 方法 3：用本仓库脚本只装依赖（按当前 Ubuntu 版本自动跳过不存在的包）

```bash
bash scripts/build-ax3000t-512m.sh --deps-only
```

Note:

- 不要在源码目录里用 root 或 sudo 执行 `make`；`sudo` 只用于安装依赖。
- 源码路径不能包含空格或中文，例如：`/home/你的用户名/immortalwrt-mt798x`。
- 如果 Ubuntu 24.04 的源里没有 `python2.7`、`libncursesw5` 等旧包，不用管，直接用方法 3，或者跳过找不到的包。

## Quickstart（与 `openwrt-21.02` 分支的 1～7 步一致）

1. 克隆 **`immortalwrt-25.12`** 分支源码：

   ```bash
   git clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
   ```

   如果 GitHub 连接不稳定，可以改用 HTTP/1.1：

   ```bash
   git -c http.version=HTTP/1.1 clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
   ```

2. 进入源码目录：

   ```bash
   cd immortalwrt-mt798x
   ```

3. 更新 feeds（获取 feeds.conf / feeds.conf.default 中的最新软件包定义）：

   ```bash
   ./scripts/feeds update -a
   ```

   > 如果某一次更新提示 `gnutls_handshake() failed`，这是 GitHub 网络抖动，重新执行同一行即可；如果只失败了一个 feed，也可以单独重试：`perl scripts/feeds update packages`。

4. 安装所有软件包链接到 `package/feeds/`：

   ```bash
   ./scripts/feeds install -a
   ```

5. 复制 AX3000T V1 512MB 硬改版专用配置到 `.config`：

   ```bash
   cp -f defconfig/ax3000t-512m-mtkuboot.config .config
   ```

   这份配置已经预先设置好：
   - 目标平台：`MediaTek` → `Filogic` → `Xiaomi Mi Router AX3000T (MTK U-Boot layout)`；
   - MTK 闭源无线：`kmod-conninfra`、`kmod-mt_wifi`、`kmod-warp`、`kmod-mediatek_hnat`；
   - MT7981 双频参数：First IF = MT7981、Second IF = NONE、Third IF = NONE、EEPROM = flash、驱动 7.6.7.3、固件 `mt7981-fw-20261117`；
   - 配套工具和 LuCI：`mtwifi-cfg-ucode`、`luci-app-mtwifi-cfg`、`luci-app-turboacc-mtk`、`luci-app-eqos-mtk`；
   - LuCI 默认集合：`luci`、`luci-theme-argon`、`luci-app-upnp` 及中文语言包。

6. **应用 `make menuconfig`，让编译者自己选择目标系统、固件包和 LuCI：**

   ```bash
   make menuconfig
   ```

   进入菜单后建议重点检查：

   - `Target System`：选择 `MediaTek`；
   - `Subtarget`：选择 `Filogic`；
   - `Target Profile`：选择 `Xiaomi Mi Router AX3000T (MTK U-Boot layout)`（对应配置名 `xiaomi_mi-router-ax3000t-mtkuboot`）；
   - `Firmware` / `Kernel modules`：确认 `kmod-conninfra`、`kmod-mt_wifi`、`kmod-warp`、`kmod-mediatek_hnat` 为 `<*>` 或 `<m>`；**不要启用 `kmod-mt76`、`kmod-mt7915e`、`kmod-mt7916` 等开源驱动**；
   - `LuCI` → `Applications`：可按需增减插件，默认已包含 `luci-app-turboacc-mtk`、`luci-app-mtwifi-cfg`、`luci-app-eqos-mtk`、`luci-app-upnp` 等；
   - `LuCI` → `Themes`：默认已包含 `luci-theme-argon`，也可以再选 `luci-theme-bootstrap`、`luci-theme-openwrt-2020` 等；
   - `LuCI` → `Translations`：默认包含 `luci-i18n-base-zh-cn` 及 MTK 插件的中文包；
   - `Base system` / `Utilities` 等：可按需添加其他软件包。

   修改完成后按方向键选择 `< Save >` 保存，再 `< Exit >` 退出。想恢复默认推荐配置，重新执行第 5 步即可。

   > 小提示：在 menuconfig 里按 `/` 可以搜索包名，例如搜索 `kmod-mt_wifi` 或 `luci-theme-argon`。如果改完配置后想先重新生成一次依赖，可执行 `make defconfig`（可选）。

7. 开始编译：

   ```bash
   make -j$(nproc)
   ```

   首次编译会下载源码、编译交叉工具链，再编译 Linux 6.12 内核和所有选中的软件包，通常需要 10～40 分钟。内存不足时可改用 `make -j4`。

## 需要改动的配置（本仓库已经处理）

| 配置项 | 本分支的处理 |
| --- | --- |
| 目标设备 | `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-mtkuboot=y`，对应 hanwckf MTK U-Boot 布局 |
| 512MB 内存 | 已修改 DTS `memory@40000000` 为 512MB |
| 512MB NAND | 已修改 mtkuboot DTS 的 `ubi` 为 `0x600000 + 0x1ea00000`，镜像大小 `501760k` |
| 闭源 Wi-Fi 驱动 | 默认开启 `kmod-mt_wifi`、`kmod-warp`、`kmod-conninfra`，不使用开源 `mt76` |
| MTK 驱动参数 | `MTK_FIRST_IF_MT7981`、`MTK_SECOND_IF_NONE`、`MTK_THIRD_IF_NONE`、`MTK_FIRST_IF_EEPROM_FLASH`、`MTK_MT_WIFI_MT7981_20261117` 等均已在 defconfig 写好 |
| LuCI | 默认加入 `luci`、`luci-light`、`luci-theme-argon`、`luci-app-turboacc-mtk`、`luci-app-mtwifi-cfg`、`luci-app-eqos-mtk`、`luci-app-upnp` 及对应中文包 |
| 硬件加速 | TurboACC 启动脚本按 21.02 工作逻辑恢复，默认 `fastpath='mediatek_hnat'`；防火墙页的 flow offloading 保持关闭 |
| RPS 优化 | 补回 21.02 的 `06_set_rps_sock_flow` 预初始化脚本 |
| PPPoE 稳定性 | 如偶发拨号失败，可在刷机后执行 `uci set network.wan6.reqprefix='no' && uci commit network && /etc/init.d/network restart` 关闭前缀委托排查 |

> 注意：21.02 里的 `luci-theme-bootstrap-mod` 在 25.12 的 LuCI feed 中没有同名包，所以本分支默认使用 `luci-theme-argon` + `luci-theme-bootstrap`；其余 21.02 常用的 LuCI 插件选择逻辑保留。

## 一键编译（可选）

如果不想手动执行上面 1～7 步，也可以直接运行仓库脚本（脚本会自动装依赖、更新 feeds、写入配置并编译）：

```bash
bash scripts/build-ax3000t-512m.sh
```

- 只装依赖：`bash scripts/build-ax3000t-512m.sh --deps-only`
- 指定线程数：`JOBS=4 bash scripts/build-ax3000t-512m.sh`
- 已经装好依赖可跳过检查：`SKIP_DEPS=1 bash scripts/build-ax3000t-512m.sh`

## 编译产物

产物目录：`bin/targets/mediatek/filogic/`

| 文件 | 用途 |
| --- | --- |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-factory.bin` | hanwckf U-Boot 网页首次刷机/升级（约 16MB） |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-sysupgrade.bin` | 已在 ImmortalWrt 中 sysupgrade 升级（约 15MB） |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-initramfs-kernel.bin` | 调试/救砖用 initramfs |
| `*.manifest`、`sha256sums`、`version.buildinfo` | 包清单、校验值、版本信息 |

## 刷机

1. 确认设备是 AX3000T V1 + 512MB NAND + 512MB 内存硬改 + hanwckf MTK U-Boot。
2. 进入 hanwckf MTK U-Boot 网页恢复模式，电脑有线网卡设为 `192.168.1.2/24`，网关 `192.168.1.1`。
3. 浏览器打开 <http://192.168.1.1>，上传 `...-mtkuboot-squashfs-factory.bin`，等待完成自动重启（不要断电）。
4. 以后升级在 LuCI「系统 → 备份/升级」上传 `...-mtkuboot-squashfs-sysupgrade.bin`，或 SSH 执行 `sysupgrade -v /tmp/...-sysupgrade.bin`。

> 不要刷带 `ubootmod` 的镜像，也不要刷原厂布局镜像。

## 刷完后验证

SSH 登录 `root@192.168.1.1`：

```bash
cat /etc/openwrt_release
uname -a
free -m
cat /proc/mtd
df -h /overlay
lsmod | grep -E 'mt_wifi|mtk_warp|conninfra|mtkhnat'
lsmod | grep -E 'mt76|mt7915|mt7916' || echo 'OK: 没有加载开源 mt76 驱动'
iwinfo
```

硬件加速通过 **网络 → 网络加速（TurboACC） → Fastpath engine → MediaTek HNAT** 开启（默认已经选好），不要到防火墙页选“硬件流量分载”：

```bash
uci show turboacc
cat /sys/kernel/debug/hnat/hook_toggle
cat /sys/kernel/debug/hnat/hnat_stats
```

预期：`turboacc.config.fastpath='mediatek_hnat'`、`hook_toggle` 输出 `enabled`、`hnat_stats` 中 `PPE num=2`，有流量时 `BIND state num` 增长。

PPPoE 偶发拨号失败时先关闭 WAN6 前缀委托：

```bash
uci set network.wan6.reqprefix='no'
uci commit network
/etc/init.d/network restart
```

如果仍不稳定，再尝试 `uci set network.wan.ipv6='0'; uci commit network; /etc/init.d/network restart` 验证是否 IPv6 协商导致，并查看 `logread | grep -iE 'pppd|pppoe|timeout'`。

## 常见问题

### `make defconfig` 打印一堆 `Recursive dependency detected` 警告

这是上游 feeds 的 Kconfig 警告（luci-app-wechat、dnsdist-full、snort3 等），只要最后写出 `.config` 即可继续。

### 编译下载失败

```bash
make download -j1 V=s
make -j$(nproc)
```

如只需重编某个包：`make package/mtk/drivers/mt_wifi/compile V=s`。

### 磁盘/内存不足

编译需要约 30GB 可用空间、建议 8GB 内存；内存不足用 `make -j4`，不要删除 `dl/` 和 `staging_dir/`。

### 为什么防火墙页“硬件流量分载”保存后又变回“无”？

MT7981 的硬件加速是 `mtkhnat`，不是 nftables flowtable 硬件驱动，防火墙页那个选项会被 fw4 回退。本分支已默认禁用防火墙 flow offloading 并默认开启 TurboACC 的 MediaTek HNAT，请在 TurboACC 页查看和切换。

## Related Repositories

- [LuCI Web Interface](https://github.com/immortalwrt/luci)
- [ImmortalWrt Packages](https://github.com/immortalwrt/packages)
- [OpenWrt Routing](https://github.com/openwrt/routing)

## Support Information

- [OpenWrt Quick Start Guide](https://openwrt.org/docs/guide-quick-start/start)
- [OpenWrt User Guide](https://openwrt.org/docs/guide-user/start)
- [OpenWrt Developer Documentation](https://openwrt.org/docs/guide-developer/start)

## License

ImmortalWrt is licensed under [GPL-2.0-only](https://spdx.org/licenses/GPL-2.0-only.html).

## Acknowledgements

- ImmortalWrt 上游：<https://github.com/immortalwrt/immortalwrt>
- hanwckf 的 MTK 闭源驱动与 U-Boot：<https://github.com/hanwckf/immortalwrt-mt798x>
- 25.12 rebase 参考：<https://github.com/chasey-dev/immortalwrt-mt798x-rebase>
- 本仓库维护：CGeschwister
