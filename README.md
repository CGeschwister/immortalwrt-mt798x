# ImmortalWrt 25.12 + MTK 闭源 Wi-Fi 驱动（小米 AX3000T V1 512MB 硬改版）

本仓库的 **`immortalwrt-25.12`** 分支基于最新 ImmortalWrt 25.12 源码（Linux 6.12），集成 **hanwckf / MTK 闭源 Wi-Fi 驱动（mt_wifi）**，并针对 **小米 AX3000T V1、硬改 512MB NAND + 512MB 内存、hanwckf MTK U-Boot** 完成了设备树和镜像大小适配。

> 本分支已按 `openwrt-21.02` 分支的实际工作逻辑修正 **TurboACC / MTK HNAT 硬件加速** 的启动脚本和默认配置，解决 25.12 初版中“防火墙页选择硬件流量分载后保存又回退为无”的问题；同时保留 21.02 的闭源 `mt_wifi` 驱动包来源。

按照本教程，在 Ubuntu 上只需要 **4 行命令** 就能从零编译出可直接刷入的固件，不需要手动改配置、不需要额外拉取第三方补丁。

- 仓库地址：<https://github.com/CGeschwister/immortalwrt-mt798x>
- 目标分支：`immortalwrt-25.12`
- 已验证环境：Ubuntu 22.04.5 LTS，12 vCPU / 8GB 内存 / 约 30GB 可用磁盘

---

## 一、适用范围（刷机/编译前务必确认）

| 项目 | 要求 |
| --- | --- |
| 设备型号 | 小米 AX3000T **V1**（MT7981B） |
| 内存 | 已硬改 **512MB 内存** |
| 闪存 | 已硬改 **512MB NAND 闪存** |
| Bootloader | **hanwckf 的 MTK U-Boot**，设备配置为 `xiaomi_mi-router-ax3000t-mtkuboot` |
| 系统 | ImmortalWrt **25.12-SNAPSHOT**，内核 **6.12.122** |
| 无线驱动 | MTK 闭源 Wi-Fi（`kmod-mt_wifi` 7.6.7.3 + 固件 `mt7981-fw-20261117`） |
| 插件 | 保持 ImmortalWrt 默认选择，并内置 MTK 闭源无线相关插件（mtwifi-cfg、turboacc-mtk、eqos-mtk） |

> **重要警告**
>
> 1. 本分支固件**只能用于已硬改 512MB NAND + 512MB 内存、且已刷 hanwckf MTK U-Boot 的 AX3000T V1**。
> 2. 原厂 256MB 闪存/内存、原厂 Bootloader、OpenWrt U-Boot 布局（`ubootmod`）的设备**不要刷**本分支产物，否则会分区不匹配、无法启动甚至变砖。
> 3. 刷机有风险，刷机前请先备份原厂校准分区/重要数据，并确认你能通过 U-Boot 恢复。

### 本分支相对上游 25.12 的 512MB 硬改适配

| 文件 | 修改内容 |
| --- | --- |
| `target/linux/mediatek/dts/mt7981b-xiaomi-mi-router-ax3000t.dtsi` | 增加 `memory@40000000`，`reg = <0 0x40000000 0 0x20000000>`，识别 512MB 内存 |
| `target/linux/mediatek/dts-ext/mt7981b-xiaomi-mi-router-ax3000t-mtkuboot.dts` | `ubi` 分区改为 `partition@600000 { label = "ubi"; reg = <0x600000 0x1ea00000>; }`，并删除旧的 `partition@7600000` |
| `target/linux/mediatek/image/filogic-ext.mk` | `Device/xiaomi_mi-router-ax3000t-mtkuboot` 的 `IMAGE_SIZE` 从 `114688k` 改为 `501760k` |

其中 UBI 可用空间约 490MB，刷机后 `/overlay` 约 395MB 可用。

---

## 二、本次针对 `openwrt-21.02` 对照修正的内容

对照 21.02 分支和实际运行中的 21.02 路由器，闭源 Wi-Fi 源包本身两边一致（均为 `mt79xx_20250408-705eb4.tar.xz`，驱动 7.6.7.3，`patches-7673`；`warp` 也是 `warp_20250408-5f71ec.tar.xz`）。真正导致硬件加速/拨号体验不同的是配套脚本和 HNAT 配置，本分支已做了以下修正：

1. **恢复 21.02 风格的非 procd `turboacc` 启动脚本**：`/etc/init.d/turboacc` 改为 `start()` 方式，并在 `reload()` 时重新执行；启动时明确把 `firewall.@defaults[0].flow_offloading=0`、`flow_offloading_hw=0`，避免 fw4 尝试不支持的 nftables 硬件流表后回退。
2. **默认开启 MediaTek HNAT**：首次启动 `uci-defaults/turboacc` 在检测到 `mtkhnat.ko` 时把 `turboacc.config.fastpath` 设为 `mediatek_hnat`，并设置 `fastpath_mh_bind_rate=30`、`fastpath_mh_update_nfct=0`。
3. **修正 LuCI 保存行为**：`luci-app-turboacc-mtk` 的 `fastpath` 选项加上 `rmempty = false`，保存时不会因为空值把选择丢掉。
4. **补回 21.02 的 RPS 预初始化脚本**：新增 `target/linux/mediatek/filogic/base-files/lib/preinit/06_set_rps_sock_flow`，写入 `rps_sock_flow_entries=1024`。
5. **`82_setup_ppenum` 不再照搬**：21.02 通过模块参数 `mtkhnat ppe_cnt=2` 设置 PPE 数量；25.12 的 `mtkhnat` 驱动改为从设备树 `mtketh-ppe-num` 读取 PPE 数量，不再接受 `ppe_cnt` 参数，照搬反而会导致脚本无效。

> **硬件流量分载到底该在哪里开？**
>
> AX3000T（MT7981）上的“硬件卸载”是 **MTK HNAT**，必须通过 LuCI：**网络 → 网络加速（TurboACC） → Fastpath engine → MediaTek HNAT**，状态页显示 `MediaTek HNAT` 即成功。
>
> LuCI：**网络 → 防火墙 → 常规设置 → Flow offloading type / 流量分载类型** 里的“硬件流量分载（Hardware flow offloading）”是给 nftables flowtable 硬件驱动用的，MT7981 的 `mtkhnat` 不是这种驱动；在防火墙页选择它时 fw4 会尝试失败并回退为“无”，看起来就是“保存后又变回无”。本分支已默认保持防火墙页为“无”，请用 TurboACC 页开启硬件加速，不要再在防火墙页选硬件分载。

---

## 三、编译环境要求

- Ubuntu **22.04 / 24.04** x86_64（物理机、VMware/VirtualBox 虚拟机均可）。
- 普通用户操作，**不要用 root 直接跑编译**（脚本只在 `apt` 安装依赖时调用 `sudo`）。
- 推荐 **4 核以上 CPU、8GB 内存、至少 30GB 可用磁盘空间**。内存不足时可用 `JOBS=4` 减少并行线程数。
- 源码路径**不能包含空格或中文**，例如使用 `/home/你的用户名/immortalwrt-mt798x`。
- 能正常访问 GitHub；脚本会自动安装 Ubuntu 编译依赖，**不需要提前手动装依赖、改配置或打补丁**。

---

## 四、一键编译（推荐，4 行命令）

打开 Ubuntu 终端，依次执行：

```bash
sudo apt-get update && sudo apt-get install -y git curl
git clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
cd immortalwrt-mt798x
bash scripts/build-ax3000t-512m.sh
```

说明：

- 第 1 行只是确保有 `git`；如果已经装过可跳过。
- 第 4 行脚本会自动完成：安装 apt 编译依赖 → `feeds update -a` → `feeds install -a` → 写入 `defconfig/ax3000t-512m-mtkuboot.config` 到 `.config` → `make defconfig` → 校验关键配置 → `make -j$(nproc)` → 输出固件路径和 SHA256。
- 首次编译视 CPU 和网络情况约 **10～40 分钟**；后续增量编译会快很多。
- 自定义并行线程数：`JOBS=4 bash scripts/build-ax3000t-512m.sh`。
- 只安装依赖、不开始编译：`bash scripts/build-ax3000t-512m.sh --deps-only`。
- 依赖已装好、想跳过检查：`SKIP_DEPS=1 bash scripts/build-ax3000t-512m.sh`。

> 注意：脚本每次运行都会用仓库里的推荐配置覆盖 `.config`。如果你想自己增删插件，请看下一节手动编译。

---

## 五、手动编译（想理解每一步 / 自定义插件时使用）

### 第 1 步：准备依赖

```bash
bash scripts/build-ax3000t-512m.sh --deps-only
```

### 第 2 步：克隆 `immortalwrt-25.12` 分支

```bash
git clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
cd immortalwrt-mt798x
```

### 第 3 步：更新并安装 feeds

```bash
./scripts/feeds update -a
./scripts/feeds install -a
```

### 第 4 步：写入专用配置并生成 `.config`

```bash
cp -f defconfig/ax3000t-512m-mtkuboot.config .config
make defconfig
```

`defconfig/ax3000t-512m-mtkuboot.config` 已经包含：

- 目标平台 `mediatek/filogic` 与设备 `xiaomi_mi-router-ax3000t-mtkuboot`；
- MTK 闭源无线驱动 `kmod-mt_wifi`、`kmod-warp`、`kmod-conninfra`、`kmod-mediatek_hnat`；
- MT7981 双频配置：First IF = MT7981、Second IF = NONE、Third IF = NONE、EEPROM 来自 flash；
- 驱动版本 7.6.7.3、固件 `mt7981-fw-20261117`；
- `mtwifi-cfg`、`wifi-dats`、`turboacc-mtk`、`eqos-mtk` 等配套工具。

> `make defconfig` 过程中可能会打印一堆 `Recursive dependency detected` 警告（例如 luci-app-wechat、dnsdist-full、snort3、knot-resolver、openappid 等 feed 包），**这是上游 Kconfig 的已知警告，不影响编译**。只要最后输出 `# configuration written to .config` 即可继续。

### 第 5 步（可选）：menuconfig 自定义插件

```bash
make menuconfig
```

- 只改你需要的插件即可；**不要取消 `kmod-mt_wifi`、`kmod-warp`、`kmod-conninfra`、`kmod-mediatek_hnat`**。
- **不要选择 `kmod-mt76*`、`kmod-mt7915e`、`kmod-mt7916` 等开源驱动**，否则会和闭源驱动冲突。
- Target 保持 `MediaTek` → `Filogic` → `Xiaomi Mi Router AX3000T (MTK U-Boot layout)`。
- 修改后保存退出，再执行一次 `make defconfig`。

### 第 6 步：编译

```bash
make -j$(nproc)
```

也可以先执行一次下载再编译（可选）：

```bash
make download -j$(nproc)
make -j$(nproc)
```

内存较小的机器可改成 `make -j4`。

### 第 7 步：检查关键配置（可选）

```bash
grep -E 'TARGET_mediatek_filogic_DEVICE_xiaomi|PACKAGE_kmod-mt_wifi|MTK_FIRST_IF_MT7981|MTK_SECOND_IF_NONE|MTK_THIRD_IF_NONE|MTK_FIRST_IF_EEPROM_FLASH|MTK_MT_WIFI_MT7981_20261117' .config
```

应全部显示 `=y`。

---

## 六、编译产物说明

编译成功后，固件位于：

```text
bin/targets/mediatek/filogic/
```

| 文件 | 用途 |
| --- | --- |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-factory.bin` | **首次刷机 / 从 hanwckf MTK U-Boot 网页升级用**（约 16MB） |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-sysupgrade.bin` | **已经运行 ImmortalWrt 时在 LuCI/SSH 里 sysupgrade 升级用**（约 15MB） |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-initramfs-kernel.bin` | 临时启动/调试/救砖用 initramfs |
| `*.manifest`、`sha256sums`、`version.buildinfo`、`config.buildinfo` | 包清单、校验值、版本与配置记录 |

固件版本号显示为 `r0-<当前分支提交哈希>`，系统版本为 `ImmortalWrt 25.12-SNAPSHOT`。

---

## 七、刷机方法（已刷好的设备升级可跳过）

1. 确认你的路由器是 **AX3000T V1 + 512MB NAND + 512MB 内存硬改 + hanwckf MTK U-Boot**。
2. 进入 hanwckf MTK U-Boot 的网页恢复模式（通常为断电后按住 Reset 再上电，具体以你刷入的 U-Boot 版本说明为准）。
3. 把电脑有线网口设置为 `192.168.1.2`，子网掩码 `255.255.255.0`，网关 `192.168.1.1`；网线连接路由器 LAN 口。
4. 浏览器打开 <http://192.168.1.1>，在 U-Boot 网页里上传：
   `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-factory.bin`
5. 等待写入完成后自动重启（过程中**不要断电**）。
6. 重启后默认后台地址为 <http://192.168.1.1>，默认用户 `root`，默认无密码；首次进入请立刻设置管理员密码。
7. 以后升级固件时：在 ImmortalWrt 的 LuCI「系统 → 备份/升级」上传 `...-squashfs-sysupgrade.bin`，或 SSH 执行 `sysupgrade -v /tmp/...-sysupgrade.bin`。

> **不要刷**文件名里带 `ubootmod` 的镜像，也不要刷原厂/stock 布局镜像；本教程只对应 `...-mtkuboot-...` 这一套产物。

---

## 八、刷完后确认驱动、HNAT 与 PPPoE

SSH 登录路由器：`ssh root@192.168.1.1`，依次执行下面命令核对。

### 8.1 系统、内存、闪存

```bash
cat /etc/openwrt_release
uname -a
free -m
cat /proc/mtd
df -h /overlay
```

预期：

- `DISTRIB_ID='ImmortalWrt'`，`DISTRIB_RELEASE='25.12-SNAPSHOT'`，`DISTRIB_TARGET='mediatek/filogic'`，`DISTRIB_ARCH='aarch64_cortex-a53'`；
- 内核 `Linux ImmortalWrt 6.12.122 ... aarch64`；
- `free -m` 的 `MemTotal` 约 `495600 kB`（约 484MiB）；
- `/proc/mtd` 中 `ubi` 分区为 `1ea00000`（约 490MB）；
- `/overlay` 约 `400.2M`，可用约 `395M`。

### 8.2 确认闭源 Wi-Fi 驱动（不是开源 mt76）

```bash
apk info | grep -E 'kmod-(mt_wifi|warp|conninfra|mediatek_hnat)|mtwifi|luci-app-(mtwifi|turboacc|eqos)'
lsmod | grep -E 'mt_wifi|mtk_warp|conninfra|mtkhnat'
lsmod | grep -E 'mt76|mt7915|mt7916' || echo 'OK: 没有加载开源 mt76 驱动'
iwinfo
```

预期：

- 已安装 `kmod-mt_wifi`、`kmod-warp`、`kmod-conninfra`、`kmod-mediatek_hnat`、`mtwifi-cfg-ucode`、`luci-app-mtwifi-cfg` 等包；
- `lsmod` 中有 `mt_wifi`、`mtk_warp`、`mtk_warp_proxy`、`conninfra`、`mtkhnat`；
- `lsmod | grep -E 'mt76|mt7915|mt7916'` **没有任何输出**；
- `iwinfo` 中 2.4G 为 `ra0`、5G 为 `rax0`，Type 为 `mtk`，Hardware 显示 `MediaTek MT7981`。

### 8.3 确认 MTK HNAT 硬件加速（正确方式）

```bash
uci show turboacc
cat /sys/kernel/debug/hnat/hook_toggle
cat /sys/kernel/debug/hnat/hnat_stats
lsmod | grep mtkhnat
```

预期：

- `turboacc.config.fastpath='mediatek_hnat'`；
- `hook_toggle` 输出 `enabled`；
- `hnat_stats` 中 `PPE num=2`，有流量时 `BIND state num` 大于 0；
- `lsmod` 中有 `mtkhnat`。

在 LuCI 中查看：**网络 → 网络加速（TurboACC）**，`FastPath Engine` 显示 `MediaTek HNAT`，`PPE0/PPE1 Bind Entries` 有进度条。

> 如果之前在 **网络 → 防火墙 → 流量分载类型** 里选择了“硬件流量分载”，请改回“无”。MT7981 的硬件加速走 TurboACC 的 `mtkhnat`，防火墙页那个硬件分载选项不是给 `mtkhnat` 用的；选它会被 fw4 回退，看起来像自己变回“无”。

### 8.4 PPPoE 拨号与偶发拨号失败排查

确认 WAN 口配置和拨号状态：

```bash
uci show network | grep -E 'wan|wan6'
ifstatus wan | head -n 30
logread | grep -iE 'pppd|pppoe|timeout|PADI|PADO|PADS' | tail -n 50
```

若出现“有时拨不上、重启/重新拨号又能上”，优先检查 IPv6 前缀委托（PD）是否被运营商/光猫异常响应：

```bash
# 仅关闭 WAN6 的前缀委托请求，保留普通 IPv6 地址获取
uci set network.wan6.reqprefix='no'
uci commit network
/etc/init.d/network restart
```

如果仍不稳定，可临时把 WAN 的 IPv6 自动获取关掉验证是否是 PPPoE IPv6 协商导致：

```bash
uci set network.wan.ipv6='0'
uci commit network
/etc/init.d/network restart
```

确认稳定后再按需恢复 IPv6；另外确认没有启用防火墙页的硬件流量分载，并按 8.3 确认 TurboACC 为 `mediatek_hnat`。

---

## 九、常见问题

### 1. `git clone` 报 GnuTLS/HTTP2 错误或非常慢

```bash
git -c http.version=HTTP/1.1 clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
```

仍有问题请更换网络或配置代理。

### 2. `make defconfig` 出现一堆 `Recursive dependency detected` 红字警告

这是上游 feeds 的 Kconfig 警告（luci-app-wechat、dnsdist-full、snort3、knot-resolver、openappid 等），**只要最后写出 `.config` 就是成功**，可以忽略警告继续编译。

### 3. 编译时报错找不到 `mt_wifi` 源码包 / 下载失败

闭源 Wi-Fi 包会从 GitHub 下载 MTK 驱动源码包。请确认网络能访问 GitHub，然后重试：

```bash
make download -j1 V=s
make -j$(nproc)
```

或只重编无线驱动包：

```bash
make package/mtk/drivers/mt_wifi/compile V=s
```

### 4. 编译内存不足 / 被杀进程

减少并行线程数：

```bash
JOBS=4 bash scripts/build-ax3000t-512m.sh
# 或手动编译时
make -j4
```

建议至少 8GB 内存；虚拟机可增加 swap。

### 5. 磁盘空间不足

编译需要约 30GB 可用空间。可先清理旧编译目录后重新克隆，或给虚拟机扩容。不要删除源码目录里的 `dl/`（删了会重新下载）和 `staging_dir/`（删了会重新编译工具链）。

### 6. 为什么启动日志里有 `ack_cts_enable=0`、`DAT config ... Fail!`、`phy_freq_adjust failed`？

这是 MTK 闭源驱动初始化时的常见提示，不影响 Wi-Fi 和路由功能；以 `iwinfo` 出现 `ra0`/`rax0` 且 Type 为 `mtk`、客户端能连接并上网为准。

### 7. 硬件流量分载为什么在防火墙页保存后又变成“无”？

原因见第二节说明：防火墙页的“硬件流量分载”需要标准 nftables flowtable 硬件驱动，而 MT7981 的闭源加速是 `mtkhnat`（通过 TurboACC 管理）。本分支已默认禁用防火墙页分载并默认启用 TurboACC 的 `mediatek_hnat`；请到 **网络 → 网络加速** 查看，不要到防火墙页开。

### 8. PPPoE 有时拨号失败怎么办？

先按 8.4 关闭 `wan6.reqprefix` 前缀委托，并确认防火墙页分载为“无”；仍不行时抓 `logread` 中 `pppd`/`pppoe` 日志，检查光猫桥接、VLAN、账号密码和运营商是否限制 IPv6 PD。

### 9. 可以自己加插件吗？

可以。按第五节执行完 `cp ... .config && make defconfig` 后，运行 `make menuconfig` 选择需要的插件，保存后再 `make -j$(nproc)`。但请保持 `kmod-mt_wifi` 和 MT7981 双频配置不变，不要混入 `kmod-mt76*`。

### 10. 每次运行脚本都会覆盖我的 `.config` 吗？

会。`scripts/build-ax3000t-512m.sh` 每次都会把 `defconfig/ax3000t-512m-mtkuboot.config` 复制成 `.config` 再 `make defconfig`，适合“一键复现默认配置”。自定义插件请用第五节手动流程。

---

## 十、仓库文件说明

| 路径 | 说明 |
| --- | --- |
| `README.md` | 本教程 |
| `defconfig/ax3000t-512m-mtkuboot.config` | AX3000T V1 512MB 硬改 + hanwckf U-Boot + MTK 闭源 Wi-Fi 专用种子配置 |
| `scripts/build-ax3000t-512m.sh` | 一键安装依赖、更新 feeds、生成 `.config` 并编译的脚本 |
| `target/linux/mediatek/dts/mt7981b-xiaomi-mi-router-ax3000t.dtsi` | 已加入 512MB 内存节点 |
| `target/linux/mediatek/dts-ext/mt7981b-xiaomi-mi-router-ax3000t-mtkuboot.dts` | 已改为 512MB NAND 的 UBI 分区布局 |
| `target/linux/mediatek/image/filogic-ext.mk` | 已把 mtkuboot 镜像大小改为 `501760k` |
| `target/linux/mediatek/filogic/base-files/lib/preinit/06_set_rps_sock_flow` | 恢复 21.02 的 RPS sock flow 初始化 |
| `package/mtk/applications/luci-app-turboacc-mtk/root/etc/init.d/turboacc` | 修正后的 MTK HNAT/TurboACC 启动脚本 |
| `package/mtk/applications/luci-app-turboacc-mtk/root/etc/uci-defaults/turboacc` | 默认开启 MediaTek HNAT、关闭冲突的防火墙 flow offload |

---

## 十一、致谢

- ImmortalWrt 上游：<https://github.com/immortalwrt/immortalwrt>
- hanwckf 的 MTK 闭源驱动与 uboot：<https://github.com/hanwckf/immortalwrt-mt798x>
- 25.12 rebase 参考：<https://github.com/chasey-dev/immortalwrt-mt798x-rebase>
- 本仓库维护：CGeschwister
