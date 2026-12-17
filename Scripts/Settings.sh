#!/bin/bash
# Scripts/Settings.sh — 运行于 wrt/ 源码根目录
set -euo pipefail

WRT_IP="${WRT_IP:-192.168.2.1}"
WRT_NAME="${WRT_NAME:-ImmortalWrt-AX6600}"

escape_sed() {
	local str="$1"
	str="${str//\\/\\\\}"
	str="${str//&/\\&}"
	str="${str//\//\\/}"
	printf '%s' "$str"
}

apply_sed_to_matches() {
	local search_dir="$1" file_name="$2" sed_expr="$3"
	local matches
	matches=$(find "$search_dir" -type f -name "$file_name" 2>/dev/null || true)
	if [ -n "$matches" ]; then
		while IFS= read -r target_file; do
			[ -n "$target_file" ] && sed -i "$sed_expr" "$target_file"
		done <<< "$matches"
	fi
}

# 1. 移除不需要的 attendedsysupgrade（防止拉入多余依赖）
apply_sed_to_matches "./feeds/luci/collections/" "Makefile" "/attendedsysupgrade/d"

# 2. 设置默认管理 IP (192.168.2.1) 与主机名 (ImmortalWrt-AX6600)
SAFE_WRT_IP="$(escape_sed "$WRT_IP")"
SAFE_WRT_NAME="$(escape_sed "$WRT_NAME")"

CFG_FILE="./package/base-files/files/bin/config_generate"
if [ -f "$CFG_FILE" ]; then
	sed -i "s/192\.168\.[0-9]*\.[0-9]*/$SAFE_WRT_IP/g" "$CFG_FILE"
	sed -i "s/hostname='[^']*'/hostname='$SAFE_WRT_NAME'/g" "$CFG_FILE"
	echo "✅ 默认 LAN IP=$WRT_IP，主机名=$WRT_NAME"
fi
apply_sed_to_matches "./feeds/luci/modules/luci-mod-system/" "flash.js" "s/192\\.168\\.[0-9]*\\.[0-9]*/$SAFE_WRT_IP/g"

# 3. 源码级三频 Wi-Fi 开箱默认信道与频宽修复（仅首次生成 /etc/config/wireless 时生效，保留配置升级绝不覆盖）
#    - 2.4G -> channel 6 / HE20 / US
#    - 5.2G (first_ch < 100) -> channel 36 / HE160 / US
#    - 5.8G (first_ch >= 100) -> channel 149 / HE80 / US（彻底避开 100–144 DFS 雷达信道，国行设备开机秒连）
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
test -f "$WIFI_UC"
python3 - "$WIFI_UC" << 'PY_WIFI'
import sys
from pathlib import Path

p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
anchor = "\t\t\tlet sae = ap_defaults && band_name == '6G';"
assert txt.count(anchor) == 1, f"mac80211.uc anchor mismatch: count={txt.count(anchor)}"

patch = """\t\t\tlet first_ch = rband.default_channel ?? band.default_channel ?? 0;
\t\t\tif (band_name == '2G') {
\t\t\t\tchannel = '6';
\t\t\t\thtmode = 'HE20';
\t\t\t} else if (band_name == '5G') {
\t\t\t\tif (first_ch >= 100) {
\t\t\t\t\tchannel = '149';
\t\t\t\t\thtmode = 'HE80';
\t\t\t\t} else {
\t\t\t\t\tchannel = '36';
\t\t\t\t\thtmode = 'HE160';
\t\t\t\t}
\t\t\t}
\t\t\tauto_htmode = null;
\t\t\tchannels = null;
""" + anchor

p.write_text(txt.replace(anchor, patch, 1), encoding="utf-8")
PY_WIFI
grep -q "channel = '149';" "$WIFI_UC"
grep -q "channel = '36';" "$WIFI_UC"
grep -q "channel = '6';" "$WIFI_UC"
echo "✅ mac80211.uc 三频默认信道修复已注入 (2.4G=ch6/HE20, 5.2G=ch36/HE160, 5.8G=ch149/HE80)"

# 4. 闪存寿命保护：合规初始化每周 fstrim 定时任务（防止高频 Docker 磨损 eMMC）
INIT_DIR="./package/base-files/files/etc/init.d"
RCD_DIR="./package/base-files/files/etc/rc.d"
UCI_DEF_DIR="./package/base-files/files/etc/uci-defaults"
mkdir -p "$INIT_DIR" "$RCD_DIR" "$UCI_DEF_DIR"

cat > "$INIT_DIR/fstrim" << 'EOF_FSTRIM'
#!/bin/sh /etc/rc.common
# Weekly fstrim manual service for Athena AX6600 eMMC flash wear leveling

START=99

start() {
	TRIM_CMD="/sbin/fstrim"
	if [ -x "/sbin/fstrim" ]; then
		TRIM_CMD="/sbin/fstrim"
	elif [ -x "/usr/sbin/fstrim" ]; then
		TRIM_CMD="/usr/sbin/fstrim"
	else
		TRIM_CMD="fstrim"
	fi
	$TRIM_CMD -av 2>&1 | logger -t fstrim
}
EOF_FSTRIM
chmod +x "$INIT_DIR/fstrim"
rm -f "$RCD_DIR/S99fstrim"

cat > "$UCI_DEF_DIR/98-default-fstrim" << 'EOF_FSTRIM_UCI'
#!/bin/sh
# 98-default-fstrim: Athena AX6600 Default Weekly fstrim Cron Initialization

SYS_PREFIX="${IPKG_INSTROOT:-${SIM_ROOT:-}}"
if [ -n "$IPKG_INSTROOT" ]; then
	exit 1
fi

CRON_DIR="$SYS_PREFIX/etc/crontabs"
CRON_FILE="$CRON_DIR/root"

# 保留配置升级或用户已有 crontab 时严格保持静默，绝不篡改用户定时任务
if [ -e "$CRON_FILE" ] || [ -L "$CRON_FILE" ]; then
	exit 0
fi

mkdir -p "$CRON_DIR"
if [ -x "/sbin/fstrim" ]; then
	TRIM_CMD="/sbin/fstrim"
elif [ -x "/usr/sbin/fstrim" ]; then
	TRIM_CMD="/usr/sbin/fstrim"
else
	TRIM_CMD="fstrim"
fi

cat > "$CRON_FILE" << EOF_CRON
0 4 * * 0 ($TRIM_CMD -av 2>&1 | logger -t fstrim)
EOF_CRON
chmod 600 "$CRON_FILE" 2>/dev/null || true

CRON_INIT="${SYS_PREFIX}/etc/init.d/cron"
if [ -x "$CRON_INIT" ]; then
	"$CRON_INIT" enable 2>/dev/null || true
	"$CRON_INIT" restart 2>/dev/null || true
fi

exit 0
EOF_FSTRIM_UCI
chmod +x "$UCI_DEF_DIR/98-default-fstrim"

# 5. 保留配置升级白名单（Docker / Carbon / Honk / Tailscale / SSH）
KEEP_DIR="./package/base-files/files/lib/upgrade/keep.d"
mkdir -p "$KEEP_DIR"
cat > "$KEEP_DIR/99-ax6600-custom" << 'EOF_KEEP'
/etc/docker/daemon.json
/etc/config/carbon
/www/luci-static/carbon/custom
/etc/apk/repositories.d/daeuniverse.list
/etc/apk/keys/daeuniverse.pem
/etc/tailscale/tailscaled.state
/root/.ssh/
EOF_KEEP
chmod 644 "$KEEP_DIR/99-ax6600-custom"

# 6. 内存水位线调优（1GB RAM 三频高并发防内存突发断流）
MIN_FREE_VAL=16384
SYSCTL_FILE="./package/base-files/files/etc/sysctl.conf"
if [ -f "$SYSCTL_FILE" ]; then
	CURRENT_VAL=$(sed -n 's/^vm\.min_free_kbytes=\([0-9]\+\).*/\1/p' "$SYSCTL_FILE" || true)
	if [ -z "$CURRENT_VAL" ]; then
		printf '\nvm.min_free_kbytes=%s\n' "$MIN_FREE_VAL" >> "$SYSCTL_FILE"
		echo "✅ sysctl 已添加 vm.min_free_kbytes=$MIN_FREE_VAL"
	elif [ "$CURRENT_VAL" -lt "$MIN_FREE_VAL" ]; then
		sed -i "s/^vm\.min_free_kbytes=.*/vm.min_free_kbytes=$MIN_FREE_VAL/" "$SYSCTL_FILE"
		echo "✅ sysctl 已提升 vm.min_free_kbytes: $CURRENT_VAL -> $MIN_FREE_VAL"
	fi
fi
