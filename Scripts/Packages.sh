#!/bin/bash
# Scripts/Packages.sh — 运行于 wrt/package/ 目录
set -euo pipefail

VER_FILE="${GITHUB_WORKSPACE:-$PWD}/package-versions.txt"

record_ver() {
	local pkg="$1" repo="$2" dir="$3"
	local branch commit
	branch="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo HEAD)"
	commit="$(git -C "$dir" rev-parse --short HEAD 2>/dev/null || echo unknown)"
	printf '%s %s %s %s\n' "$pkg" "$repo" "$branch" "$commit" >> "$VER_FILE"
}

clone_with_retry() {
	local target="$1"
	shift
	local attempt
	for attempt in 1 2 3; do
		rm -rf "$target"
		if git clone --depth=1 "$@" "$target"; then
			return 0
		fi
		echo "⚠️ git clone $target 第 $attempt 次失败，等待重试..." >&2
		sleep 5
	done
	return 1
}

# 1. 拉取 luci-theme-carbon 主题
rm -rf ../feeds/luci/themes/luci-theme-carbon 2>/dev/null || true
clone_with_retry luci-theme-carbon https://github.com/mrjoechen/luci-theme-carbon.git
record_ver "luci-theme-carbon" "mrjoechen/luci-theme-carbon" "luci-theme-carbon"
echo "✅ 已拉取 luci-theme-carbon"

# 2. 拉取 luci-app-partexp（eMMC 独立分区扩容助手）
rm -rf ../feeds/luci/applications/luci-app-partexp 2>/dev/null || true
clone_with_retry luci-app-partexp --single-branch --branch main https://github.com/sirpdboy/luci-app-partexp.git
record_ver "luci-app-partexp" "sirpdboy/luci-app-partexp" "luci-app-partexp"
echo "✅ 已拉取 luci-app-partexp"

# 3. 拉取 daeuniverse/openwrt-packages，保留 honk / luci-app-honk / luci-lib-daeuniverse / vmlinux-btf
clone_with_retry daeuniverse https://github.com/daeuniverse/openwrt-packages.git
# 保留 daeuniverse/.git 以便 luci.mk 为 luci-app-honk / luci-lib-daeuniverse 生成正确版本号
rm -rf \
	daeuniverse/dae \
	daeuniverse/luci-app-dae \
	daeuniverse/vmlinux-btf-builtin \
	daeuniverse/.github \
	daeuniverse/docs \
	daeuniverse/keys \
	daeuniverse/scripts \
	daeuniverse/src
record_ver "daeuniverse" "daeuniverse/openwrt-packages" "daeuniverse"

HONK_VER="$(sed -n 's/^PKG_VERSION:=\$(if \$(HONK_VERSION),\$(HONK_VERSION),\([^)]*\))/\1/p' daeuniverse/honk/Makefile | head -n1)"
HONK_TAG="$(sed -n 's/^HONK_GIT_TAG:=\$(if \$(HONK_GIT_TAG),\$(HONK_GIT_TAG),\([^)]*\))/\1/p' daeuniverse/honk/Makefile | head -n1)"
HONK_VER="${HONK_VER:-0.1.0_beta7}"
HONK_TAG="${HONK_TAG:-v0.1.0-beta.7}"
echo "✅ honk 目标版本: ${HONK_VER} (${HONK_TAG})"

# 4. 生成独立的 vmlinux-btf 提取脚本与 Makefile：从真实编译产出的 vmlinux 提取精确原始 BTF，避免内核 uImage.itb 超出 6MiB HLOS 分区
cat > daeuniverse/vmlinux-btf/gen-btf.sh << 'EOF'
#!/bin/sh
set -eu
LINUX_DIR="$1"
OUT_FILE="$2"
KERNEL_BUILD_DIR="$(dirname "$LINUX_DIR")"

VMLINUX=""
for cand in "$LINUX_DIR/vmlinux" "$LINUX_DIR/vmlinux.debug" "$KERNEL_BUILD_DIR/vmlinux.debug"; do
  if [ -s "$cand" ]; then
    VMLINUX="$cand"
    break
  fi
done
test -n "$VMLINUX"

mkdir -p "$(dirname "$OUT_FILE")"
pahole --btf_encode_detached="$OUT_FILE" "$VMLINUX"
test -s "$OUT_FILE"
MAGIC="$(od -An -tx1 -N2 "$OUT_FILE" | tr -d ' \n')"
test "$MAGIC" = "9feb"
ls -lh "$OUT_FILE"
EOF
chmod 755 daeuniverse/vmlinux-btf/gen-btf.sh

cat > daeuniverse/vmlinux-btf/Makefile << 'EOF'
# OpenWrt package: vmlinux-btf (detached BTF generated from compiled kernel vmlinux)

PKG_DIR:=$(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=vmlinux-btf
PKG_VERSION:=$(if $(LINUX_VERSION),$(LINUX_VERSION),6.18)
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/vmlinux-btf
  SECTION:=kernel
  CATEGORY:=Kernel
  TITLE:=Detached kernel BTF (vmlinux) for CO-RE eBPF programs
  URL:=https://github.com/QiuSimons/vmlinux-btf
  LICENSE:=GPL-2.0-only
  DEPENDS:=
  EXTRA_DEPENDS:=kernel (=$(LINUX_VERSION)~$(LINUX_VERMAGIC)-r$(LINUX_RELEASE))
endef

define Package/vmlinux-btf/description
 Detached BTF blob generated from this build's kernel DWARF info so honk/dae
 works without inflating uImage.itb past the 6 MiB 0:HLOS partition limit.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
	sh "$(PKG_DIR)/gen-btf.sh" "$(LINUX_DIR)" "$(PKG_BUILD_DIR)/vmlinux"
endef

define Package/vmlinux-btf/install
	$(INSTALL_DIR) $(1)/usr/lib/debug/boot
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/vmlinux $(1)/usr/lib/debug/boot/vmlinux
	$(LN) vmlinux $(1)/usr/lib/debug/boot/vmlinux-$(LINUX_VERSION)
	$(INSTALL_DIR) $(1)/usr/share/vmlinux-btf
	printf '%s\n' "$(PKG_VERSION)" > $(1)/usr/share/vmlinux-btf/version
endef

$(eval $(call BuildPackage,vmlinux-btf))
EOF
echo "✅ 已生成独立 vmlinux-btf 提取脚本与 Makefile"

# 5. 生成独立的 prepare-honk.sh（避免 Make Build/Prepare 二次展开 $$ 变量）
cat > daeuniverse/honk/prepare-honk.sh << 'EOF'
#!/bin/sh
set -eu
TAG="$1"
DL_DIR="$2"
PKG_BUILD_DIR="$3"

TARBALL="honk-core-${TAG}-aarch64-unknown-linux-musl-full.tar.gz"
DIR_NAME="honk-core-${TAG}-aarch64-unknown-linux-musl-full"
URL="https://github.com/daeuniverse/honk/releases/download/${TAG}/${TARBALL}"
SHA_URL="https://github.com/daeuniverse/honk/releases/download/${TAG}/SHA256SUMS"

mkdir -p "$DL_DIR" "$PKG_BUILD_DIR"
curl -fsSL --retry 3 "$SHA_URL" -o "$PKG_BUILD_DIR/SHA256SUMS"
EXPECTED_SHA="$(awk -v f="$TARBALL" '$2 == f {print $1}' "$PKG_BUILD_DIR/SHA256SUMS")"
test -n "$EXPECTED_SHA"

if [ ! -f "$DL_DIR/$TARBALL" ] || ! echo "$EXPECTED_SHA  $DL_DIR/$TARBALL" | sha256sum -c - >/dev/null 2>&1; then
  curl -fsSL --retry 3 "$URL" -o "$DL_DIR/$TARBALL.tmp"
  mv -f "$DL_DIR/$TARBALL.tmp" "$DL_DIR/$TARBALL"
fi
echo "$EXPECTED_SHA  $DL_DIR/$TARBALL" | sha256sum -c -

tar -xzf "$DL_DIR/$TARBALL" -C "$PKG_BUILD_DIR" "${DIR_NAME}/honk-core" "${DIR_NAME}/LICENSE"
mv -f "$PKG_BUILD_DIR/${DIR_NAME}/honk-core" "$PKG_BUILD_DIR/honk-core"
mv -f "$PKG_BUILD_DIR/${DIR_NAME}/LICENSE" "$PKG_BUILD_DIR/LICENSE"
rm -rf "$PKG_BUILD_DIR/${DIR_NAME}"
chmod +x "$PKG_BUILD_DIR/honk-core"
EOF
chmod 755 daeuniverse/honk/prepare-honk.sh

# 5. 重写 honk/Makefile：直接封装官方静态链接的 musl-full 预编译包，保留完整 eBPF ELF 段
cat > daeuniverse/honk/Makefile << 'EOF'
# OpenWrt package: honk (prebuilt static musl-full binary wrapper)

PKG_DIR:=$(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

include $(TOPDIR)/rules.mk

RSTRIP:=:
STRIP:=:

PKG_NAME:=honk
PKG_VERSION:=__HONK_VER__
PKG_RELEASE:=1
HONK_GIT_TAG:=__HONK_TAG__

PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/honk
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=Web Servers/Proxies
  TITLE:=eBPF transparent proxy engine (honk-core) with embedded UI
  URL:=https://github.com/daeuniverse/honk
  LICENSE:=GPL-3.0-only
  DEPENDS:=+libstdcpp +kmod-veth +kmod-sched-core +kmod-sched-bpf \
           +kmod-nft-core +kmod-nft-queue +kmod-nfnetlink-queue \
           +kmod-nf-conntrack +vmlinux-btf +v2ray-geoip +v2ray-geosite
endef

define Package/honk/description
 honk is an eBPF transparent proxy engine (prebuilt static musl-full binary
 with Clash API, native API, and embedded doona dashboard).
endef

define Build/Prepare
	sh "$(PKG_DIR)/prepare-honk.sh" "$(HONK_GIT_TAG)" "$(DL_DIR)" "$(PKG_BUILD_DIR)"
endef

define Build/Compile
	true
endef

define Package/honk/conffiles
/etc/config/honk
/etc/honk/config.dae
endef

define Package/honk/preinst
#!/bin/sh
[ -z "$${IPKG_INSTROOT}" ] || exit 0
enabled="$$(uci -q get honk.config.enabled)"
[ -z "$$enabled" ] || echo "$$enabled" > /tmp/honk-autostart
exit 0
endef

define Package/honk/postinst
#!/bin/sh
[ -z "$${IPKG_INSTROOT}" ] || exit 0
case "$$(uci -q get honk.config.enabled)" in
1|on|true|yes|enabled) /etc/init.d/honk restart ;;
esac
exit 0
endef

define Package/honk/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/honk-core $(1)/usr/bin/honk-core
	$(INSTALL_DIR) $(1)/usr/share/licenses/honk
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/LICENSE $(1)/usr/share/licenses/honk/LICENSE
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) $(PKG_DIR)/files/honk.init $(1)/etc/init.d/honk
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) $(PKG_DIR)/files/honk.config $(1)/etc/config/honk
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) $(PKG_DIR)/files/honk.uci-defaults $(1)/etc/uci-defaults/90-honk-autostart
	$(INSTALL_DIR) $(1)/etc/honk
	$(INSTALL_CONF) $(PKG_DIR)/files/config.dae $(1)/etc/honk/config.dae
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	printf '%s\n' '/etc/honk/data/' > $(1)/lib/upgrade/keep.d/honk
	$(INSTALL_DIR) $(1)/usr/share/honk
	$(LN) ../v2ray/geoip.dat $(1)/usr/share/honk/geoip.dat
	$(LN) ../v2ray/geosite.dat $(1)/usr/share/honk/geosite.dat
endef

$(eval $(call BuildPackage,honk))
EOF

sed -i "s/__HONK_VER__/${HONK_VER}/g; s/__HONK_TAG__/${HONK_TAG}/g" daeuniverse/honk/Makefile
echo "✅ 已生成 honk 预编译封装 Makefile"
