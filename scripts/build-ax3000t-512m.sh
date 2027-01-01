#!/usr/bin/env bash
# ImmortalWrt 25.12 + MTK closed-source Wi-Fi build script
# Device: Xiaomi Mi Router AX3000T V1, 512MB RAM + 512MB NAND mod, hanwckf MTK U-Boot layout
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

CONFIG_FILE="$ROOT/defconfig/ax3000t-512m-mtkuboot.config"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"
DEPS_ONLY=0

usage() {
  cat <<'EOF'
用法: bash scripts/build-ax3000t-512m.sh [选项]

选项:
  --deps-only   只安装 Ubuntu/Debian 编译依赖，不开始编译
  -h, --help    显示本帮助

环境变量:
  JOBS=4        指定并行编译线程数（默认等于 CPU 核数）
  SKIP_DEPS=1   跳过依赖检查与 apt 安装
EOF
}

for arg in "$@"; do
  case "$arg" in
    --deps-only) DEPS_ONLY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $arg" >&2; usage; exit 2 ;;
  esac
done

log() { printf '\n\033[1;32m[AX3000T]\033[0m %s\n' "$*"; }
fail() { printf '\n\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || fail "请不要用 root 运行本脚本；请用普通用户运行，安装依赖时脚本会自动调用 sudo。"
[ -f "$ROOT/rules.mk" ] && [ -f "$ROOT/scripts/feeds" ] || fail "请在 immortalwrt-25.12 分支的源码根目录中运行本脚本。"
[ -f "$ROOT/defconfig/ax3000t-512m-mtkuboot.config" ] || fail "找不到配置文件: $CONFIG_FILE（请确认在 immortalwrt-25.12 分支）。"

case "$ROOT" in
  *" "*) fail "源码路径不能包含空格: $ROOT" ;;
esac
if printf '%s' "$ROOT" | LC_ALL=C grep -q '[^ -~]'; then
  fail "源码路径不能包含中文或其他非 ASCII 字符: $ROOT"
fi

missing=()
for c in gcc g++ make git curl rsync patch diff gawk awk gettext file perl python3 unzip bzip2 gzip tar wget find xargs stat realpath; do
  command -v "$c" >/dev/null 2>&1 || missing+=("$c")
done
missing_hdr=0
for h in /usr/include/openssl/ssl.h /usr/include/ncurses.h /usr/include/zlib.h /usr/include/libelf.h; do
  [ -f "$h" ] || missing_hdr=1
done

if [ "${#missing[@]}" -gt 0 ] || [ "$missing_hdr" -eq 1 ]; then
  if [ "${SKIP_DEPS:-0}" = "1" ]; then
    fail "缺少编译依赖: ${missing[*]:-开发头文件}（已设置 SKIP_DEPS=1，不自动安装）"
  fi
  command -v apt-get >/dev/null 2>&1 || fail "缺少依赖且当前系统没有 apt-get，请在 Ubuntu/Debian 上运行，或自行安装: ${missing[*]:-libssl-dev libncurses-dev zlib1g-dev libelf-dev}"
  command -v sudo >/dev/null 2>&1 || fail "需要 sudo 来安装编译依赖"
  log "缺少编译依赖，开始用 apt 安装（需要输入当前用户密码）..."
  sudo apt-get update
  PKGS=(
    build-essential gcc g++ make perl python3 python3-setuptools python3-pip python3-ply python3-docutils
    git curl wget rsync patch diffutils tar gzip unzip zip bzip2 xz-utils file bc time cpio
    flex bison gawk gettext libncurses-dev libssl-dev zlib1g-dev libelf-dev
    device-tree-compiler swig libmpc-dev libmpfr-dev libgmp3-dev libltdl-dev libglib2.0-dev
    libxml2-dev libffi-dev pkgconf cmake ninja-build automake autoconf libtool-bin
    ccache squashfs-tools lzma lzop xxd help2man intltool xmlto
    gcc-multilib g++-multilib libc6-dev-i386 lib32gcc-s1
  )
  AVAILABLE=()
  for p in "${PKGS[@]}"; do
    if apt-cache show "$p" >/dev/null 2>&1; then
      AVAILABLE+=("$p")
    else
      log "当前 Ubuntu/Debian 源没有 $p，跳过"
    fi
  done
  [ "${#AVAILABLE[@]}" -gt 0 ] || fail "apt 源中找不到任何可安装的编译依赖"
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${AVAILABLE[@]}"
else
  log "编译依赖检查通过，跳过 apt 安装"
fi

if [ "$DEPS_ONLY" -eq 1 ]; then
  log "依赖安装完成（--deps-only），未开始编译"
  exit 0
fi

log "1/4 更新并安装 feeds（首次约 1-3 分钟）..."
./scripts/feeds update -a
./scripts/feeds install -a

log "2/4 写入 AX3000T 512MB + MTK 闭源 Wi-Fi 配置并生成 .config ..."
cp -f "$CONFIG_FILE" .config
make defconfig

for key in \
  CONFIG_TARGET_mediatek_filogic_DEVICE_xiaomi_mi-router-ax3000t-mtkuboot \
  CONFIG_PACKAGE_kmod-mt_wifi \
  CONFIG_PACKAGE_kmod-warp \
  CONFIG_PACKAGE_kmod-conninfra \
  CONFIG_PACKAGE_kmod-mediatek_hnat \
  CONFIG_PACKAGE_mtwifi-cfg-ucode \
  CONFIG_PACKAGE_luci-app-mtwifi-cfg \
  CONFIG_PACKAGE_luci-theme-argon \
  CONFIG_PACKAGE_luci-i18n-argon-config-zh-cn \
  CONFIG_PACKAGE_luci-i18n-base-zh-cn \
  CONFIG_PACKAGE_luci-app-store \
  CONFIG_PACKAGE_luci-compat \
  CONFIG_PACKAGE_luci-lib-taskd \
  CONFIG_PACKAGE_taskd \
  CONFIG_MTK_FIRST_IF_MT7981 \
  CONFIG_MTK_SECOND_IF_NONE \
  CONFIG_MTK_THIRD_IF_NONE \
  CONFIG_MTK_FIRST_IF_EEPROM_FLASH \
  CONFIG_MTK_MT_WIFI_MT7981_20261117; do
  grep -q "^${key}=y$" .config || fail "关键配置未生效: $key=y（请保持 defconfig/ax3000t-512m-mtkuboot.config 原样，并确认 istore feed 已成功更新）"
done
log "关键配置校验通过"

log "3/4 开始编译，CPU 线程数: $JOBS（首次约 10-40 分钟）..."
if ! make -j"$JOBS"; then
  fail "编译失败。可执行 make V=s 查看详细错误；若是下载问题，重试 make download -j1 V=s 后再编译。"
fi

ART="$ROOT/bin/targets/mediatek/filogic"
FACTORY="$ART/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-factory.bin"
SYS="$ART/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-squashfs-sysupgrade.bin"
INITRAMFS="$ART/immortalwrt-mediatek-filogic-xiaomi_mi-router-ax3000t-mtkuboot-initramfs-kernel.bin"

log "4/4 编译完成，检查产物..."
[ -f "$FACTORY" ] || fail "未找到 factory 固件: $FACTORY"
[ -f "$SYS" ] || fail "未找到 sysupgrade 固件: $SYS"
ls -lh "$FACTORY" "$SYS" "$INITRAMFS" 2>/dev/null || true
sha256sum "$FACTORY" "$SYS"
log "全部完成！产物目录: $ART"
