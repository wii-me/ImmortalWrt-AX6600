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

# 3. 源码级三频 Wi-Fi 开箱默认信道、频宽、SSID 与无密码设置（仅首次生成 /etc/config/wireless 时生效，保留配置升级绝不覆盖）
#    - 2.4G -> SSID X--X / channel 6 / HE20 / US / 无密码
#    - 5.2G (first_ch < 100) -> SSID X / channel 36 / HE160 / US / 无密码
#    - 5.8G (first_ch >= 100) -> SSID X- / channel 149 / HE80 / US / 无密码（彻底避开 100–144 DFS 雷达信道，国行设备开机秒连）
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
test -f "$WIFI_UC"
python3 - "$WIFI_UC" << 'PY_WIFI'
import sys
from pathlib import Path

p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
anchor = "\t\t\tlet sae = ap_defaults && band_name == '6G';"
assert txt.count(anchor) == 1, f"mac80211.uc anchor mismatch: count={txt.count(anchor)}"

patch = """\t\t\tlet custom_ssid = null;
\t\t\tlet first_ch = rband.default_channel ?? band.default_channel ?? 0;
\t\t\tif (band_name == '2G') {
\t\t\t\tchannel = '6';
\t\t\t\thtmode = 'HE20';
\t\t\t\tcustom_ssid = 'X--X';
\t\t\t} else if (band_name == '5G') {
\t\t\t\tif (first_ch >= 100) {
\t\t\t\t\tchannel = '149';
\t\t\t\t\thtmode = 'HE80';
\t\t\t\t\tcustom_ssid = 'X-';
\t\t\t\t} else {
\t\t\t\t\tchannel = '36';
\t\t\t\t\thtmode = 'HE160';
\t\t\t\t\tcustom_ssid = 'X';
\t\t\t\t}
\t\t\t}
\t\t\tauto_htmode = null;
\t\t\tchannels = null;
""" + anchor

txt = txt.replace(anchor, patch, 1)

old_iface = """\t\t\tset_section(iface, 'wifi-iface', {
\t\t\t\tdevice: name, network: 'lan', mode: 'ap',
\t\t\t\tssid: defaults?.ssid || (ap_defaults ? default_ssid(band_name, rband.default_channel ?? band.default_channel) : 'OWRT'),
\t\t\t\tencryption: defaults?.encryption || (sae ? 'sae+ccmp' : 'psk2+ccmp'),
\t\t\t\tieee80211w: sae ? '2' : null,
\t\t\t\tkey: defaults?.key || (ap_defaults && preset ? preset.key : '12345678'), disabled: needs_country ? '1' : '0'
\t\t\t});"""

new_iface = """\t\t\tset_section(iface, 'wifi-iface', {
\t\t\t\tdevice: name, network: 'lan', mode: 'ap',
\t\t\t\tssid: defaults?.ssid || custom_ssid || (ap_defaults ? default_ssid(band_name, rband.default_channel ?? band.default_channel) : 'OWRT'),
\t\t\t\tencryption: defaults?.encryption || 'none',
\t\t\t\tieee80211w: null,
\t\t\t\tkey: defaults?.key || null, disabled: needs_country ? '1' : '0'
\t\t\t});"""

assert txt.count(old_iface) == 1, f"mac80211.uc wifi-iface anchor mismatch: count={txt.count(old_iface)}"
p.write_text(txt.replace(old_iface, new_iface, 1), encoding="utf-8")
PY_WIFI
grep -q "channel = '149';" "$WIFI_UC"
grep -q "channel = '36';" "$WIFI_UC"
grep -q "channel = '6';" "$WIFI_UC"
grep -q "custom_ssid = 'X--X';" "$WIFI_UC"
grep -q "custom_ssid = 'X';" "$WIFI_UC"
grep -q "custom_ssid = 'X-';" "$WIFI_UC"
grep -q "encryption: defaults?.encryption || 'none'" "$WIFI_UC"
echo "✅ mac80211.uc 三频默认 SSID (X--X / X / X-)、无密码与信道修复已注入"

# 3b. 默认网口角色互换：2.5G 口 (wan) 改为 LAN，第 1 个千兆口 (lan1) 改为 WAN
NET_BOARD="./target/linux/qualcommax/ipq60xx/base-files/etc/board.d/02_network"
test -f "$NET_BOARD"
python3 - "$NET_BOARD" << 'PY_NET'
import sys
from pathlib import Path

p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
old_entry = "\tglinet,gl-ax1800|\\\n\tjdcloud,re-cs-02|\\\n"
assert txt.count(old_entry) == 1, f"02_network jdcloud,re-cs-02 anchor mismatch: count={txt.count(old_entry)}"
new_entry = (
    "\tjdcloud,re-cs-02)\n"
    '\t\tucidef_set_interfaces_lan_wan "wan lan2 lan3 lan4" "lan1"\n'
    "\t\t;;\n"
    "\tglinet,gl-ax1800|\\\n"
)
p.write_text(txt.replace(old_entry, new_entry, 1), encoding="utf-8")
PY_NET
grep -q 'ucidef_set_interfaces_lan_wan "wan lan2 lan3 lan4" "lan1"' "$NET_BOARD"
echo "✅ 02_network 网口角色已互换 (LAN: wan+lan2+lan3+lan4, WAN: lan1)"

# 3c. 默认关闭 nss-wifi-drv 闭源固件接管（改走纯开源 Linux qca-edma / qca-ppe 主机路径，规避闭源收包环偶发微断流并释放约 120 MiB 内存）
NSS_WIFI_CFG="./package/qca-nss/nss-wifi-drv/files/nss-wifi.config"
test -f "$NSS_WIFI_CFG"
sed -i "s/^\([[:space:]]*option offload '\)1'/\10'/" "$NSS_WIFI_CFG"
grep -qE "^[[:space:]]*option offload '0'" "$NSS_WIFI_CFG"
echo "✅ nss-wifi.config 默认已设为 offload='0'（纯开源主机路径）"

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
