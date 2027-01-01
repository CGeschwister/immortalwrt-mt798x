# ImmortalWrt 25.12（小米 AX3000T V1 512MB 硬改 + MTK 闭源 Wi-Fi）

> [!IMPORTANT]
> 本分支是 **`immortalwrt-25.12`**：ImmortalWrt 25.12-SNAPSHOT + MTK 闭源 Wi-Fi 驱动，仅适用于 **小米 AX3000T V1（MT7981B，已硬改 512MB NAND + 512MB 内存，使用 hanwckf 的 MTK U-Boot 布局）**。
>
> 如果设备是原厂 256MB 闪存、原厂内存或原厂 U-Boot，**不要刷本分支的固件，也不要用这份 defconfig 直接编译**。

<img src="https://avatars.githubusercontent.com/u/53193414?s=200&v=4" alt="logo" width="200" height="200" align="right">

## 目录

- [一、项目简介](#一项目简介)
- [二、适用设备与禁止事项](#二适用设备与禁止事项)
- [三、本分支特性与已修改文件](#三本分支特性与已修改文件)
- [四、许可证与使用许可](#四许可证与使用许可)
- [五、编译环境与权限要求](#五编译环境与权限要求)
- [六、安装编译依赖](#六安装编译依赖)
- [七、Quickstart：一步一步自己编译（1～10 步）](#七quickstart一步一步自己编译110-步)
- [八、make menuconfig 菜单说明](#八make-menuconfig-菜单说明)
- [九、一键编译脚本说明](#九一键编译脚本说明)
- [十、编译产物与校验](#十编译产物与校验)
- [十一、刷机教程](#十一刷机教程)
- [十二、刷机后功能验证](#十二刷机后功能验证)
- [十三、iStore、Argon 主题与中文设置](#十三istoreargon-主题与中文设置)
- [十四、硬件加速（HNAT）与 PPPoE 排查](#十四硬件加速hnat与-pppoe-排查)
- [十五、常见问题与排错](#十五常见问题与排错)
- [十六、参考仓库与致谢](#十六参考仓库与致谢)

---

## 一、项目简介

本仓库基于 ImmortalWrt 25.12 和 hanwckf 的 MTK 闭源 Wi-Fi 驱动方案，为 **小米 AX3000T V1 硬改版（512MB NAND + 512MB 内存 + hanwckf MTK U-Boot）** 提供可直接编译的默认配置、设备树、镜像布局、HNAT/TurboACC 修复、LuCI 默认插件以及中文文档。

默认登录信息：

| 项目 | 默认值 |
| --- | --- |
| 管理地址 | <http://192.168.1.1> 或 <http://immortalwrt.lan> |
| 用户名 | `root` |
| 初始密码 | 无密码（首次进入后请立即在「系统 → 管理权」设置密码） |
| SSH | `ssh root@192.168.1.1` |

> 安全提醒：刚刷完机时 `root` 没有密码，任何能连到你 LAN/WAN 的设备都可能尝试登录。请先设置强密码，不要在公网直接暴露 LuCI 或 SSH。

---

## 二、适用设备与禁止事项

### 2.1 必须同时满足的条件

| 项目 | 要求 |
| --- | --- |
| 设备型号 | 小米 AX3000T **V1**（MT7981B，不要选 V2 或其他机型） |
| 内存 | 已硬改 **512MB 内存**（DTS `memory@40000000` 为 512MB） |
| 闪存 | 已硬改 **512MB NAND 闪存**（UBI 分区 `0x600000 + 0x1ea00000`） |
| Bootloader | **hanwckf 的 MTK U-Boot**（设备配置 `xiaomi_mi-router-ax3000t-mtkuboot`） |
| 系统 | ImmortalWrt 25.12-SNAPSHOT，Linux 6.12.x |
| 无线驱动 | MTK 闭源 Wi-Fi（`kmod-mt_wifi` 7.6.7.3、`kmod-warp`、`kmod-conninfra`） |
| 硬件加速 | `kmod-mediatek_hnat` + `luci-app-turboacc-mtk`（TurboACC 的 MediaTek HNAT） |

### 2.2 禁止事项

- **不要**在原厂 256MB 闪存、原厂内存或原厂 U-Boot 上刷本分支固件。
- **不要**刷带 `ubootmod`（OpenWrt U-Boot 布局）或原厂布局的镜像。
- **不要**同时启用开源 `kmod-mt76`、`kmod-mt7915e`、`kmod-mt7916` 与 MTK 闭源 `kmod-mt_wifi`，否则无线会冲突或无法启动。
- **不要**在源码目录里使用 `sudo make` 或 `root` 用户执行 `make`；`sudo` 只用于安装系统依赖。
- **不要**把源码放在包含空格或中文的路径中（例如 `C:\Users\...` 或 `/home/你的名字/新建文件夹` 都不行），推荐 `/home/<用户名>/immortalwrt-mt798x`。

---

## 三、本分支特性与已修改文件

### 3.1 已修改的源码

| 文件 | 作用 |
| --- | --- |
| `target/linux/mediatek/dts/mt7981b-xiaomi-mi-router-ax3000t.dtsi` | 增加 512MB 内存节点：`memory@40000000` 的 `reg = <0 0x40000000 0 0x20000000>` |
| `target/linux/mediatek/dts-ext/mt7981b-xiaomi-mi-router-ax3000t-mtkuboot.dts` | mtkuboot 布局；UBI 分区改为 `0x600000 + 0x1ea00000`；删除会被覆盖的 `partition@7600000` |
| `target/linux/mediatek/image/filogic-ext.mk` | AX3000T mtkuboot 的 `IMAGE_SIZE := 501760k`，并保留 `KERNEL_IN_UBI := 1` 与 `factory.bin` / `sysupgrade.bin` |
| `feeds.conf.default` | 使用 ImmortalWrt 25.12 的 packages / luci / routing / telephony / video feed，并增加 iStore feed：`src-git istore https://github.com/istoreos/istore.git;main` |
| `defconfig/ax3000t-512m-mtkuboot.config` | 默认目标、512MB 适配、MTK 闭源 Wi-Fi、TurboACC、LuCI、Argon 中文、UPnP、iStore 的完整配置 |
| `scripts/build-ax3000t-512m.sh` | 一键安装依赖、更新 feeds、写入配置、校验关键配置、编译并检查产物 |
| `package/mtk/applications/luci-app-turboacc-mtk/root/etc/init.d/turboacc` | 恢复 21.02 风格的非 procd `start()`/`reload()`；默认 `fastpath='mediatek_hnat'`；强制关闭防火墙页 flow offloading |
| `package/mtk/applications/luci-app-turboacc-mtk/root/etc/uci-defaults/turboacc` | 首次启动初始化 TurboACC 配置并关闭 firewall flow offloading |
| `package/mtk/applications/luci-app-turboacc-mtk/htdocs/luci-static/resources/view/turboacc.js` | LuCI TurboACC 页面修复（保留 fastpath 选择） |
| `target/linux/mediatek/filogic/base-files/lib/preinit/06_set_rps_sock_flow` | 补回 21.02 的 RPS 预初始化脚本 |

### 3.2 默认软件包

- **目标系统**：`MediaTek` → `Filogic` → `Xiaomi Mi Router AX3000T (MTK U-Boot layout)`
- **MTK 闭源无线**：`kmod-conninfra`、`kmod-mt_wifi`、`kmod-warp`、`kmod-mediatek_hnat`
- **MTK 工具与 LuCI**：`mtwifi-cfg-ucode`、`luci-app-mtwifi-cfg`、`luci-app-turboacc-mtk`、`luci-app-eqos-mtk` 及对应中文包
- **LuCI**：`luci`、`luci-base`、`luci-light`、`luci-theme-argon`、`luci-app-upnp`
- **中文语言包**：`luci-i18n-base-zh-cn`、`luci-i18n-argon-config-zh-cn`、`luci-i18n-upnp-zh-cn` 以及 MTK 插件中文包
- **iStore 商店**：`luci-app-store`、`luci-compat`、`luci-lua-runtime`、`luci-lib-xterm`、`luci-lib-taskd`、`taskd`
- **禁用 video feed**：`# CONFIG_FEED_video is not set`。原因是 25.12 下载服务器的 `packages/aarch64_cortex-a53/video/packages.adb` 返回 404，禁用后可避免 apk/LuCI 软件源报错。

### 3.3 已知说明

- `luci-theme-bootstrap-mod` 在 25.12 的 LuCI feed 中没有同名包，因此本分支使用 `luci-theme-argon` + 默认 bootstrap 主题。
- 21.02 分支里的 `patches-7673/022-fix-saenguine.patch`、`023-fix-saenguine-2.patch` 是旧版合并补丁；25.12 分支已经有更新版的 `042`～`064` 补丁系列（含 `047-fix-sae-authentication-state-on-association.patch`、`055-fix-sae-instance-cleanup.patch`、`063-fix-sae-authentication-failure-notification.patch`、`064-fix-sae-comeback-token-index.patch` 等），**不要把 21.02 的旧补丁直接复制过来**。
- MT7981 的硬件加速不是防火墙页的 nftables flowtable 硬件卸载，而是 `mtkhnat` + TurboACC；防火墙页的「硬件流量分载」会被 fw4 回退，请使用 TurboACC 页面的 MediaTek HNAT。

---

## 四、许可证与使用许可

### 4.1 本仓库代码

- 本仓库基于 ImmortalWrt 上游，整体按 **GPL-2.0-only** 发布，详见根目录 [`COPYING`](COPYING) 和 [`LICENSES/GPL-2.0`](LICENSES/GPL-2.0)。
- 仓库内还包含其他许可证文本：`BSD-2-Clause`、`BSD-3-Clause`、`GPL-1.0`、`ISC`、`Linux-syscall-note`、`MIT`，分别位于 [`LICENSES/`](LICENSES/) 目录。具体文件适用哪种许可证，以其文件头 SPDX 标识、包内 `PKG_LICENSE` 或 `LICENSE` 为准。
- 在遵守 GPL-2.0-only 条款的前提下，你可以使用、修改和分发本仓库中属于 GPL-2.0-only 的代码。分发编译出的固件时，请同时遵守 GPL 的源代码提供义务（例如在发布页面附上对应源码仓库链接和修改说明）。
- 本仓库不提供任何明示或暗示的担保；刷机、硬改和编译造成的数据丢失、设备损坏由操作者自行承担。

### 4.2 第三方组件许可

| 组件 | 许可证 / 说明 | 上游 |
| --- | --- | --- |
| ImmortalWrt | GPL-2.0-only | <https://github.com/immortalwrt/immortalwrt> |
| OpenWrt / ImmortalWrt feeds（packages、luci、routing、telephony） | 各软件包独立许可证（GPL、MIT、BSD、Apache-2.0 等），以各包 Makefile 的 `PKG_LICENSE` 为准 | <https://github.com/immortalwrt/packages>、<https://github.com/immortalwrt/luci> |
| MTK 闭源 Wi-Fi 驱动与固件（`kmod-mt_wifi`、`kmod-warp`、`kmod-conninfra`、`kmod-mediatek_hnat`、`mt7981-fw-20261117` 等） | **MediaTek 专有 / 闭源许可**，不是 GPL；仅按 MediaTek 及上游提供的授权条款使用，本仓库不对这些二进制文件重新授权 | <https://github.com/hanwckf/immortalwrt-mt798x> |
| hanwckf MTK U-Boot | 独立开源项目，遵循其仓库许可证；刷 U-Boot 风险较高，请先确认设备和工具匹配 | <https://github.com/hanwckf/immortalwrt-mt798x> |
| luci-theme-argon（Argon 主题） | Apache-2.0 / MIT（以 `themes/luci-theme-argon/Makefile` 的 `PKG_LICENSE` 为准） | <https://github.com/jerrykuku/luci-theme-argon> |
| iStore（`istoreos/istore`） | MIT License（Copyright 2021 易有云团队） | <https://github.com/istoreos/istore> |
| TurboACC / `luci-app-turboacc-mtk` | 按其源文件头部版权与许可证（包含 Lean、Tianling Shen 等作者声明） | 本仓库 `package/mtk/applications/luci-app-turboacc-mtk/` |

> 说明：iStore 本身是 MIT 许可，但 iStore 里下载安装的第三方插件/IPK/APK 包各自遵循其原作者许可证，安装前请自行确认插件来源和许可。

### 4.3 使用许可（你可以做什么）

- **可以**：按本 README 自行编译、修改配置、添加/删减插件，用于个人设备或实验室测试。
- **可以**：fork 本仓库并按 GPL-2.0-only 及第三方许可条款分发你的修改；分发固件时请保留许可证、版权声明和源码链接。
- **需要特别遵守**：涉及 MTK 闭源驱动、固件、warp/conninfra 等专有组件时，请遵守 MediaTek 的授权范围，不要把它们当作 GPL 代码或声称拥有其版权。
- **不可以**：删除或伪造原版权声明后声称整个仓库/固件为自有闭源作品；不可以使用本仓库从事违法活动或未经授权攻击他人网络。

---

## 五、编译环境与权限要求

### 5.1 推荐环境

| 项目 | 推荐配置 |
| --- | --- |
| 操作系统 | Ubuntu 22.04 LTS / 24.04 LTS x86_64（WSL2 也可，但建议原生 Ubuntu 或 VMware 虚拟机） |
| CPU | 至少 4 核（8 核以上更快） |
| 内存 | 至少 8GB，推荐 16GB |
| 磁盘 | 至少 30GB 可用空间，推荐 50GB |
| 网络 | 能访问 GitHub、ImmortalWrt 下载服务器和所需软件源 |
| 用户 | **普通用户**，不要用 root 直接编译 |

> 如果你是 VMware 里的 Ubuntu：请确保虚拟机已经分配至少 4 核 CPU、8GB 内存和 40GB 以上磁盘，并在编译期间不要挂起虚拟机。

### 5.2 权限说明

- 安装 APT 依赖时需要 `sudo`（会提示输入当前用户的密码）；编译阶段不需要 `sudo`。
- 如果 `make` 过程中出现 `Permission denied`，先检查是否是之前用 `sudo make` 生成过 root 所有的文件；必要时修正源码目录所有者，而不是继续用 sudo 编译。
- 不要在 `/root`、`/usr/src` 或带空格/中文的目录中编译。

---

## 六、安装编译依赖

以下三种方法任选一种即可。

### 方法 1：与 `openwrt-21.02` 分支教程相同的 APT 依赖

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

> 说明：Ubuntu 24.04 的软件源可能没有 `python2.7`、`libncursesw5` 等旧包，命令会提示找不到包但不影响后续；遇到这种情况优先用方法 3 的脚本自动跳过不存在的包。

### 方法 2：ImmortalWrt 官方一键依赖脚本

```bash
sudo bash -c 'bash <(curl -sL https://build-scripts.immortalwrt.eu.org/init_build_environment.sh)'
```

### 方法 3：用本仓库脚本只装依赖（推荐）

在克隆好本仓库的 `immortalwrt-25.12` 分支后执行：

```bash
bash scripts/build-ax3000t-512m.sh --deps-only
```

脚本会检查系统里已存在的编译工具和头文件，只安装缺少的包；当前 Ubuntu 源里不存在的包会自动跳过。

---

## 七、Quickstart：一步一步自己编译（1～10 步）

以下命令均在普通用户的 Linux 终端执行，**不要加 sudo**（除了前面安装依赖）。

### 第 1 步：确认系统与当前用户

```bash
whoami
pwd
df -h .
```

确认当前不是 root，当前目录有足够空间，且路径中没有空格和中文。

### 第 2 步：克隆 `immortalwrt-25.12` 分支

```bash
git clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
```

如果 GitHub 连接不稳定，可以改用 HTTP/1.1：

```bash
git -c http.version=HTTP/1.1 clone --depth=1 -b immortalwrt-25.12 https://github.com/CGeschwister/immortalwrt-mt798x.git
```

如果之前已经克隆过，进入目录后更新到最新提交：

```bash
git pull --ff-only origin immortalwrt-25.12
```

> 如果 `git pull` 提示本地有修改，先确认你自己改了什么；只想用最新默认配置时，先备份个人修改，再执行 `git fetch origin immortalwrt-25.12 && git reset --hard origin/immortalwrt-25.12`（这会丢弃本地未提交修改，谨慎使用）。

### 第 3 步：进入源码目录并确认分支与文件

```bash
cd immortalwrt-mt798x
git branch --show-current
ls feeds.conf.default defconfig/ax3000t-512m-mtkuboot.config scripts/build-ax3000t-512m.sh
```

`git branch --show-current` 应输出 `immortalwrt-25.12`，三个文件都应存在。

### 第 4 步：更新 feeds

```bash
./scripts/feeds update -a
```

这一步会拉取：

- `packages`（ImmortalWrt packages，`openwrt-25.12`）
- `luci`（ImmortalWrt LuCI，`openwrt-25.12`）
- `routing`、`telephony`、`video`（OpenWrt，`openwrt-25.12`）
- `istore`（`https://github.com/istoreos/istore.git;main`，用于内置 iStore 商店）

如果提示 `gnutls_handshake() failed` 或网络超时，重新执行同一行即可；也可以单独更新某个 feed：

```bash
perl scripts/feeds update packages
perl scripts/feeds update luci
perl scripts/feeds update istore
```

### 第 5 步：安装所有 feed 包链接

```bash
./scripts/feeds install -a
```

安装完成后，`package/feeds/istore/luci-app-store`、`package/feeds/luci/luci-theme-argon` 等目录应该存在。可以检查：

```bash
ls package/feeds/istore/luci-app-store
ls package/feeds/luci/luci-theme-argon
```

### 第 6 步：复制 AX3000T 512MB 硬改版默认配置

```bash
cp -f defconfig/ax3000t-512m-mtkuboot.config .config
```

这份配置已经设置：

- `Target System`：`MediaTek`
- `Subtarget`：`Filogic`
- `Target Profile`：`Xiaomi Mi Router AX3000T (MTK U-Boot layout)`（符号 `xiaomi_mi-router-ax3000t-mtkuboot`）
- MTK 闭源无线：`kmod-conninfra`、`kmod-mt_wifi`、`kmod-warp`、`kmod-mediatek_hnat`
- MT7981 双频参数：First IF = MT7981、Second IF = NONE、Third IF = NONE、EEPROM = flash、驱动 7.6.7.3、固件 `mt7981-fw-20261117`
- 配套工具和 LuCI：`mtwifi-cfg-ucode`、`luci-app-mtwifi-cfg`、`luci-app-turboacc-mtk`、`luci-app-eqos-mtk`
- LuCI 默认集合：`luci`、`luci-base`、`luci-light`、`luci-theme-argon`、`luci-i18n-argon-config-zh-cn`、`luci-i18n-base-zh-cn`、`luci-app-upnp`、`luci-i18n-upnp-zh-cn`
- iStore 商店：`luci-app-store`、`luci-compat`、`luci-lua-runtime`、`luci-lib-xterm`、`luci-lib-taskd`、`taskd`
- 禁用 video feed：`# CONFIG_FEED_video is not set`

### 第 7 步：生成并校验 `.config`

```bash
make defconfig
```

`make defconfig` 会按依赖关系补全配置，可能打印上游的 `Recursive dependency detected` 警告，这通常是上游 feeds 的 Kconfig 警告；只要命令结束且 `.config` 生成正常，可以继续。

建议检查关键配置是否保留：

```bash
grep -E 'CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-mtkuboot|CONFIG_PACKAGE_kmod-mt_wifi|CONFIG_PACKAGE_kmod-warp|CONFIG_PACKAGE_kmod-conninfra|CONFIG_PACKAGE_kmod-mediatek_hnat|CONFIG_PACKAGE_luci-app-store|CONFIG_PACKAGE_luci-compat|CONFIG_PACKAGE_luci-theme-argon|CONFIG_PACKAGE_luci-i18n-argon-config-zh-cn' .config
```

预期这些行都显示 `=y`。如果缺少，重新执行第 4～7 步，或执行 `bash scripts/build-ax3000t-512m.sh` 让脚本检查并报错提示。

### 第 8 步：运行 `make menuconfig` 按自己需求选择

```bash
make menuconfig
```

菜单操作基础：

- 方向键：移动光标
- `Enter`：进入子菜单或确认
- `Y`：选为内置 `<*>`；`M`：编译为模块 `<m>`（部分包只能 `<*>`）；`N`：不选 `< >`
- `/`：搜索配置项名称，例如搜索 `luci-app-store`、`kmod-mt_wifi`
- `Esc` 两次或选择 `< Exit >`：返回上一级
- `< Save >`：保存 `.config`；`< Exit >`：退出

需要重点确认的菜单见下一节「八、make menuconfig 菜单说明」。修改完成后保存退出；如果想恢复仓库默认配置，重新执行第 6 步即可。

### 第 9 步：下载源码包（可选但推荐）并开始编译

先单独下载所有源码压缩包，失败时更容易定位网络问题：

```bash
make download -j8 V=s
```

然后开始编译：

```bash
make -j$(nproc)
```

- 首次编译会先编译交叉工具链、Linux 6.12 内核、所有选中的软件包，通常需要 **10～40 分钟**（取决于 CPU 和网络）。
- 内存不足（例如只有 8GB）时改用 `make -j4`，避免 OOM。
- 需要看详细编译日志时使用：

```bash
make V=s -j1
```

- 如果只想重新编译某个包，例如 MTK 无线驱动：

```bash
make package/mtk/drivers/mt_wifi/compile V=s
```

### 第 10 步：确认编译成功与产物校验

编译结束后，产物位于：

```text
bin/targets/mediatek/filogic/
```

检查核心文件并计算 SHA256：

```bash
ls -lh bin/targets/mediatek/filogic/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-*
sha256sum bin/targets/mediatek/filogic/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-*.bin
```

如果编译失败，请保留最后 50～100 行错误日志，先根据第十五节排查；不要直接刷未完成的固件。

---

## 八、make menuconfig 菜单说明

进入 `make menuconfig` 后，按以下顺序检查。

### 8.1 目标系统与设备

| 菜单路径 | 应选择 / 确认 | 对应配置符号 |
| --- | --- | --- |
| `Target System` | `MediaTek` | `CONFIG_TARGET_mediatek=y` |
| `Subtarget` | `Filogic` | `CONFIG_TARGET_mediatek_filogic=y` |
| `Target Profile` | `Xiaomi Mi Router AX3000T (MTK U-Boot layout)` | `CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-mtkuboot=y` |
| `Target Images` | 保持默认（包含 squashfs、factory、sysupgrade、initramfs 等） | — |

### 8.2 内核模块与固件

路径通常为 `Kernel modules` → `Wireless Drivers` / `Network Support` / `Other modules`，也可以在 `Firmware` 中查看固件：

- 必须为 `<*>` 或 `<m>` 的 MTK 闭源组件：
  - `kmod-conninfra`
  - `kmod-mt_wifi`
  - `kmod-warp`
  - `kmod-mediatek_hnat`
- 必须**不要**选择/启用的开源驱动：
  - `kmod-mt76`、`kmod-mt76-core`、`kmod-mt76-connac`
  - `kmod-mt7915e`、`kmod-mt7915-firmware`、`kmod-mt7916-firmware`、`kmod-mt7986-firmware`
  - `mt7986-wo-firmware` 等开源无线固件（如果不需要）
- 如果菜单里没有看到某个包，可能位于 `LuCI` → `Applications` 或需要先确认第 5 步 `feeds install -a` 成功。

### 8.3 LuCI 插件与主题

路径：`LuCI`

- `LuCI` → `Applications`：
  - 默认应已选：`luci-app-turboacc-mtk`、`luci-app-mtwifi-cfg`、`luci-app-eqos-mtk`、`luci-app-upnp`、`luci-app-store`
  - 可按需添加其他插件；添加前确认它支持 25.12 的 ucode/JS LuCI 和 apk 包管理。
- `LuCI` → `Themes`：
  - 默认应已选：`luci-theme-argon`
  - 可选：`luci-theme-bootstrap`、`luci-theme-openwrt-2020` 等。
- `LuCI` → `Translations`：
  - 默认应已选：`luci-i18n-base-zh-cn`、`luci-i18n-argon-config-zh-cn`、`luci-i18n-upnp-zh-cn`、`luci-i18n-turboacc-mtk-zh-cn`、`luci-i18n-mtwifi-cfg-zh-cn`、`luci-i18n-eqos-mtk-zh-cn`
  - 如需繁体中文可另选 `luci-i18n-base-zh-tw` 等。

### 8.4 其他常用菜单

- `Base system`：基础系统工具（不要取消 `busybox`、`opkg`/`apk`、`uci`、`procd` 等基础包）。
- `Utilities`：可按需添加 `curl`、`wget`、`nano`、`vim`、`htop`、`tmux` 等；iStore 依赖的 `curl`、`tar` 会由依赖自动选上。
- `Network`：`luci-app-upnp` 等已包含；如需其他网络工具可在此添加。

保存退出后，建议再执行一次 `make defconfig` 或直接开始编译；如果改了目标设备或砍掉了无线驱动，编译出的固件将不符合本 README 的刷机条件。

---

## 九、一键编译脚本说明

如果不想手动执行第 4～10 步，可以直接运行：

```bash
bash scripts/build-ax3000t-512m.sh
```

脚本执行流程：

1. 检查是否为普通用户、源码路径是否包含空格/中文、是否有 `rules.mk` 和 `scripts/feeds`。
2. 检查编译工具和头文件；缺少依赖时用 `sudo apt-get` 安装（自动跳过当前源不存在的包）。
3. 执行 `./scripts/feeds update -a` 和 `./scripts/feeds install -a`。
4. 复制 `defconfig/ax3000t-512m-mtkuboot.config` 为 `.config` 并执行 `make defconfig`。
5. 校验关键配置：目标设备、MTK 闭源无线、`mtwifi-cfg-ucode`、`luci-app-mtwifi-cfg`、`luci-theme-argon`、`luci-i18n-argon-config-zh-cn`、`luci-i18n-base-zh-cn`、`luci-app-store`、`luci-compat`、`luci-lib-taskd`、`taskd`、MTK 参数等；缺少任意一项会直接报错退出。
6. 执行 `make -j"$JOBS"`，完成后检查 factory、sysupgrade、initramfs 产物并输出 SHA256。

可用参数和环境变量：

```bash
# 只安装依赖，不编译
bash scripts/build-ax3000t-512m.sh --deps-only

# 指定并行线程数
JOBS=4 bash scripts/build-ax3000t-512m.sh

# 已安装好依赖，跳过依赖检查与 apt
SKIP_DEPS=1 bash scripts/build-ax3000t-512m.sh
```

> 注意：脚本默认使用仓库的 `feeds.conf.default` 和 `defconfig/ax3000t-512m-mtkuboot.config`；如果你在 `make menuconfig` 中改过配置，请先备份自己的 `.config`，脚本会重新用 defconfig 覆盖 `.config`。

---

## 十、编译产物与校验

产物目录：`bin/targets/mediatek/filogic/`

| 文件 | 用途 |
| --- | --- |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-factory.bin` | hanwckf MTK U-Boot 网页首次刷机/恢复用（约 16MB 级） |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-sysupgrade.bin` | 已在 ImmortalWrt 系统中升级用（LuCI 或 sysupgrade 命令） |
| `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-initramfs-kernel.bin` | 调试 / 救砖用 initramfs（不是日常系统） |
| `*.manifest` | 固件中包含的软件包清单，可用于确认 iStore、Argon 中文包是否编入 |
| `sha256sums` | 产物 SHA256 校验文件 |
| `version.buildinfo` | 构建版本信息 |

检查固件里是否包含关键包：

```bash
grep -E 'luci-app-store|luci-theme-argon|luci-i18n-argon-config-zh-cn|kmod-mt_wifi|kmod-warp' \
  bin/targets/mediatek/filogic/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot.manifest
```

每次发布固件时，请保留对应的 `.manifest` 和 `sha256sums`，方便刷机前核对。

---

## 十一、刷机教程

1. 确认设备是 **AX3000T V1 + 512MB NAND + 512MB 内存硬改 + hanwckf MTK U-Boot**。
2. 进入 hanwckf MTK U-Boot 网页恢复模式：电脑有线网卡设为 `192.168.1.2/24`，网关 `192.168.1.1`。
3. 浏览器打开 <http://192.168.1.1>。
4. 在 U-Boot 网页中选择 **factory.bin**：
   `immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-factory.bin`
   上传后等待烧写自动重启，**期间不要断电、不要拔网线**。
5. 首次进入 ImmortalWrt（<http://192.168.1.1>），设置 root 密码、确认无线和网络正常。
6. 以后升级：在 LuCI「系统 → 备份/升级」上传 `...-squashfs-sysupgrade.bin`，或 SSH 执行：

   ```bash
   scp immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-sysupgrade.bin root@192.168.1.1:/tmp/
   ssh root@192.168.1.1
   sysupgrade -v /tmp/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-sysupgrade.bin
   ```

> 再次强调：**不要刷带 `ubootmod` 的镜像，也不要刷原厂布局镜像**；不要把 `initramfs-kernel.bin` 当日常固件长期使用。

---

## 十二、刷机后功能验证

SSH 登录 `root@192.168.1.1`，依次执行：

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

预期结果：

- `OPENWRT_ARCH` 是 `aarch64_cortex-a53`，`DISTRIB_ID` 为 `ImmortalWrt`，版本为 25.12-SNAPSHOT 左右；
- 内核为 Linux 6.12.x；
- `MemTotal` 约 495MB 左右（512MB 内存硬改生效）；
- `/proc/mtd` 和 `df -h /overlay` 显示 UBI/overlay 已扩展到约 490MB 级；
- `lsmod` 能看到 `conninfra`、`mt_wifi`、`mtk_warp`、`mtkhnat` 等闭源模块；
- 第二条 `lsmod | grep mt76...` 应输出 `OK` 或无输出；
- `iwinfo` 显示 `ra0`、`rax0`（或对应 2.4G/5G 接口），驱动类型为 MTK 闭源驱动。

进一步查看驱动信息：

```bash
dmesg | grep -iE 'mt_wifi|mtk_warp|conninfra|mtkhnat' | tail -n 30
cat /proc/net/wireless
```

---

## 十三、iStore、Argon 主题与中文设置

### 13.1 确认 iStore 已编入

刷机后执行：

```bash
apk info -e luci-app-store && echo 'iStore: OK'
apk info -e luci-theme-argon && echo 'Argon: OK'
apk info -e luci-i18n-argon-config-zh-cn && echo 'Argon 中文包: OK'
```

如果 `apk info -e` 不支持，可改用：

```bash
ls /usr/share/luci/menu.d/ | grep -i store
ls /www/luci-static/argon/ | head
```

LuCI 页面中通常会看到 **iStore** 菜单；进入后即可看到商店界面。

### 13.2 Argon 主题与中文

1. 登录 LuCI，进入「系统 → 语言和界面（Language and Style）」（不同版本菜单名可能略有差异，也可能在「系统 → 系统」下）。
2. 将「语言」设为「简体中文」；将「主题」设为「Argon」。
3. 保存并应用后刷新页面。
4. Argon 配置页及其界面会使用 `luci-i18n-argon-config-zh-cn` 的中文翻译；如果某些第三方插件没有中文语言包，对应页面仍可能显示英文，这是插件本身未提供翻译，不是编译错误。

### 13.3 iStore 使用注意事项

- iStore 源里的插件来自第三方，部分插件依赖旧版 `luci-compat` / Lua 运行时或只提供 x86/arm 的旧 IPK；在 25.12（apk、ucode LuCI）上不一定全部可安装。
- 安装插件前建议先确认设备是 `aarch64_cortex-a53`，并先在 SSH 中备份当前配置：`sysupgrade -b /tmp/backup.tar.gz`。
- 如果 iStore 页面能打开但安装插件失败，先看 LuCI 的软件包管理/日志，确认是网络源、架构不匹配还是依赖冲突；不要随意强行覆盖系统基础包。
- iStore 本身按 MIT 许可发布；从 iStore 安装的第三方包遵循各自许可证。

---

## 十四、硬件加速（HNAT）与 PPPoE 排查

### 14.1 开启和验证 MediaTek HNAT

本分支默认 `turboacc.config.fastpath='mediatek_hnat'`，并且强制关闭防火墙页的 flow offloading。刷机后在 LuCI 中进入：

`网络 → 网络加速（TurboACC） → Fastpath engine → MediaTek HNAT`

不要到「网络 → 防火墙」里选择「硬件流量分载」；那个选项对应 nftables flowtable 硬件卸载，在 MT7981 上会被 fw4 回退。

命令行验证：

```bash
uci show turboacc
cat /sys/kernel/debug/hnat/hook_toggle
cat /sys/kernel/debug/hnat/hnat_stats
```

预期：

- `turboacc.config.fastpath='mediatek_hnat'`；
- `hook_toggle` 输出 `enabled`；
- `hnat_stats` 中能看到 `PPE num=2` 等 MT7981 信息；
- 有流量经过时 `BIND state num` 增长。

如果 `hook_toggle` 不是 `enabled`，检查模块是否加载并重启 TurboACC：

```bash
lsmod | grep mtkhnat
/etc/init.d/turboacc restart
sleep 1
cat /sys/kernel/debug/hnat/hook_toggle
```

### 14.2 PPPoE 偶发拨号失败

先查看日志：

```bash
logread | grep -iE 'pppd|pppoe|timeout'
```

可以尝试关闭 WAN6 前缀委托：

```bash
uci set network.wan6.reqprefix='no'
uci commit network
/etc/init.d/network restart
```

如果仍不稳定，再临时关闭 WAN IPv6 验证是否是 IPv6 协商导致：

```bash
uci set network.wan.ipv6='0'
uci commit network
/etc/init.d/network restart
```

如确定是 MTU 或运营商兼容问题，请结合 `logread` 中的 PPPoE 日志调整 `network.wan.mtu` 等参数；修改前先备份 `/etc/config/network`。

---

## 十五、常见问题与排错

### 15.1 `feeds update -a` 失败

- 现象：`gnutls_handshake() failed`、`fatal: unable to access`、`TLS timeout`。
- 处理：重试 `./scripts/feeds update -a`；或单独更新 `perl scripts/feeds update istore`、`perl scripts/feeds update luci`；检查系统时间是否正确（`timedatectl`），以及是否能访问 GitHub。

### 15.2 `make menuconfig` 里找不到 `luci-app-store` 或 Argon 中文包

- 确认 `feeds.conf.default` 包含 `src-git istore https://github.com/istoreos/istore.git;main`；
- 重新执行 `./scripts/feeds update -a && ./scripts/feeds install -a`；
- 检查 `package/feeds/istore/luci-app-store` 和 `package/feeds/luci/luci-theme-argon` 是否存在；
- 在 menuconfig 中按 `/` 搜索 `luci-app-store`、`luci-i18n-argon-config-zh-cn`。

### 15.3 编译时提示 `Recursive dependency detected`

这是上游 feeds 的 Kconfig 依赖警告（例如部分第三方包之间的循环依赖），只要 `make defconfig` 最终生成 `.config` 且关键配置检查通过，一般可以继续；如果 `make` 真的失败，请查看具体包名和错误行。

### 15.4 下载失败或编译中断

```bash
make download -j1 V=s
make -j$(nproc)
```

如果下载的是某个包，可先删除损坏的压缩包再重试；不要删除整个 `dl/` 目录，除非确认是严重缓存损坏。

### 15.5 磁盘或内存不足

- 至少预留 30GB～50GB 磁盘；
- 8GB 内存建议 `make -j4`，关闭其他占内存程序；
- 虚拟机用户请检查 VMware 的内存和磁盘分配，而不是只扩容宿主机。

### 15.6 防火墙页「硬件流量分载」保存后又变回「无」

这是正常现象：MT7981 使用 `mtkhnat`，不是 nftables flowtable 硬件驱动，本分支已主动关闭 firewall flow offloading。请在 TurboACC 页面查看「MediaTek HNAT」状态，不要用防火墙页的开关判断。

### 15.7 无线接口没有 `ra0` / `rax0`

```bash
lsmod | grep -E 'mt_wifi|warp|conninfra'
dmesg | grep -iE 'mt_wifi|warp|conninfra' | tail -n 50
cat /etc/config/wireless
```

检查是否误选了 `kmod-mt76` 等开源驱动，或者 `defconfig` 中的 MTK 参数被改掉。

### 15.8 设备无法启动 / 刷机失败

- 确认使用的是 `xiaomi_mi-router-ax3000t-mtkuboot` 产物，不是 `ubootmod` 或原厂布局；
- 确认 NAND/内存硬改和 hanwckf U-Boot 已正确安装；
- 进入 U-Boot 恢复模式重新刷 `factory.bin`；如果 U-Boot 也被破坏，需要使用编程器或按硬件改造方案救砖。

---

## 十六、参考仓库与致谢

- ImmortalWrt 上游：<https://github.com/immortalwrt/immortalwrt>
- ImmortalWrt LuCI：<https://github.com/immortalwrt/luci>
- ImmortalWrt Packages：<https://github.com/immortalwrt/packages>
- OpenWrt Routing：<https://github.com/openwrt/routing>
- hanwckf 的 MTK 闭源驱动与 U-Boot：<https://github.com/hanwckf/immortalwrt-mt798x>
- 25.12 rebase 参考：<https://github.com/chasey-dev/immortalwrt-mt798x-rebase>
- Argon 主题：<https://github.com/jerrykuku/luci-theme-argon>
- iStore：<https://github.com/istoreos/istore>
- 本仓库维护：CGeschwister

## Support Information

- [OpenWrt Quick Start Guide](https://openwrt.org/docs/guide-quick-start/start)
- [OpenWrt User Guide](https://openwrt.org/docs/guide-user/start)
- [OpenWrt Developer Documentation](https://openwrt.org/docs/guide-developer/start)
