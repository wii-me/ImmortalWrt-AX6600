#!/bin/bash
# .github/scripts/verify-release-assets.sh — 校验 Release 产物完备性并生成中文发布摘要
set -euo pipefail

ASSET_DIR=""
EXPECTED_MATRIX='["docker","nodocker"]'
REV=""
WRT_HASH=""
BODY_OUT=""
SKIP_BIN="0"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dir) ASSET_DIR="$2"; shift 2 ;;
    --matrix) EXPECTED_MATRIX="$2"; shift 2 ;;
    --rev) REV="$2"; shift 2 ;;
    --wrt-hash) WRT_HASH="$2"; shift 2 ;;
    --body-out) BODY_OUT="$2"; shift 2 ;;
    --skip-bin) SKIP_BIN="1"; shift ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$ASSET_DIR" ] || [ ! -d "$ASSET_DIR" ]; then
  echo "::error::产物目录不存在: ${ASSET_DIR:-<empty>}" >&2
  exit 1
fi

python3 - "$ASSET_DIR" "$EXPECTED_MATRIX" "$REV" "$WRT_HASH" "$BODY_OUT" "$SKIP_BIN" << 'PY_VERIFY'
import json
import os
import re
import subprocess
import sys
from pathlib import Path

asset_dir = Path(sys.argv[1]).resolve()
variants = json.loads(sys.argv[2])
rev = sys.argv[3].strip()
wrt_hash = sys.argv[4].strip()
body_out = sys.argv[5].strip()
skip_bin = sys.argv[6] == "1"

SHARED_REQUIRED = [
    "honk",
    "luci-app-honk",
    "luci-lib-daeuniverse",
    "vmlinux-btf",
    "v2ray-geoip",
    "v2ray-geosite",
    "tailscale",
    "luci-app-tailscale-community",
    "luci-theme-carbon",
    "nlbwmon",
    "luci-app-nlbwmon",
    "luci-app-partexp",
    "samba4-server",
    "luci-app-samba4",
    "wsdd2",
    "luci-app-athena-led",
    "fullconenat-sonic",
    "dnsmasq-full",
    "fstrim",
    "zram-swap",
    "kmod-nss-wifi-drv",
]

DOCKER_REQUIRED = [
    "dockerd",
    "docker",
    "docker-compose",
    "tini",
    "luci-app-dockerman",
    "luci-i18n-dockerman-zh-cn",
]

NODOCKER_FORBIDDEN = [
    "dockerd",
    "docker",
    "docker-compose",
    "containerd",
    "runc",
    "tini",
    "luci-app-dockerman",
    "luci-i18n-dockerman-zh-cn",
]

GLOBAL_FORBIDDEN = [
    "luci-app-openclash",
    "luci-app-passwall",
    "luci-app-passwall2",
    "luci-app-adguardhome",
    "luci-app-upnp",
    "luci-app-p910nd",
    "kmod-usb-printer",
    "luci-app-https-dns-proxy",
]

MAX_BIN_BYTES = 256 * 1024 * 1024
MIN_BIN_BYTES = 20 * 1024 * 1024

errors = []
sha_map = {}

if not skip_bin:
    sha_file = asset_dir / "sha256sums.txt"
    if not sha_file.is_file():
        errors.append("缺少 sha256sums.txt")
    else:
        proc = subprocess.run(
            ["sha256sum", "-c", "sha256sums.txt"],
            cwd=asset_dir,
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            errors.append(f"sha256sum -c 失败:\n{proc.stdout}\n{proc.stderr}".strip())
        for line in sha_file.read_text(encoding="utf-8").splitlines():
            parts = line.split()
            if len(parts) >= 2:
                sha_map[parts[1].lstrip("*")] = parts[0]

    vb_file = asset_dir / "version.buildinfo"
    if not vb_file.is_file() or not vb_file.read_text(encoding="utf-8").strip():
        errors.append("缺少或空的 version.buildinfo")

variant_manifests = {}
variant_git_vers = {}
bin_rows = []

for variant in variants:
    label = "有 Docker 版" if variant == "docker" else "无 Docker 版"

    # 1. Check .bin files
    if not skip_bin:
        for img_type in ("factory", "sysupgrade"):
            matches = sorted(asset_dir.glob(f"immortalwrt-ax6600-{variant}-*squashfs-{img_type}.bin"))
            if len(matches) != 1:
                errors.append(f"[{variant}] 预期找到 1 个 {img_type}.bin，实际找到 {len(matches)} 个")
                continue
            bin_path = matches[0]
            size = bin_path.stat().st_size
            if size >= MAX_BIN_BYTES:
                errors.append(f"[{variant}] {bin_path.name} 体积 {size} 字节超出 256 MiB 上限")
            elif size <= MIN_BIN_BYTES:
                errors.append(f"[{variant}] {bin_path.name} 体积 {size} 字节异常偏小")
            digest = sha_map.get(bin_path.name, "")
            if not digest:
                errors.append(f"[{variant}] sha256sums.txt 中缺少 {bin_path.name}")
            bin_rows.append((label, variant, img_type.capitalize(), bin_path.name, size, digest))

    # 2. Check Config
    cfg_matches = sorted(asset_dir.glob(f"Config-ax6600-{variant}-*.txt"))
    if len(cfg_matches) != 1:
        errors.append(f"[{variant}] 预期找到 1 份 Config-ax6600-{variant}-*.txt，实际找到 {len(cfg_matches)} 份")
    else:
        cfg_lines = set(cfg_matches[0].read_text(encoding="utf-8").splitlines())
        for req_line in (
            "CONFIG_KERNEL_DEBUG_INFO=y",
            "# CONFIG_KERNEL_DEBUG_INFO_BTF is not set",
            "CONFIG_TARGET_SQUASHFS_BLOCK_SIZE=1024",
        ):
            if req_line not in cfg_lines:
                errors.append(f"[{variant}] {cfg_matches[0].name} 缺少 {req_line}")
        if "CONFIG_KERNEL_DEBUG_INFO_BTF=y" in cfg_lines or "CONFIG_KERNEL_DEBUG_INFO_REDUCED=y" in cfg_lines:
            errors.append(f"[{variant}] {cfg_matches[0].name} 错误开启了内核内嵌 BTF 或精简 DWARF")

    # 3. Check Manifest
    man_path = asset_dir / f"immortalwrt-qualcommax-ipq60xx-{variant}.manifest"
    if not man_path.is_file():
        errors.append(f"[{variant}] 缺少 {man_path.name}")
        continue

    pkgs = {}
    for line in man_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        if " - " in line:
            pkg, ver = line.split(" - ", 1)
            pkgs[pkg.strip()] = ver.strip()
    variant_manifests[variant] = pkgs

    for pkg in SHARED_REQUIRED:
        if pkg not in pkgs:
            errors.append(f"[{variant}] manifest 缺少共享必需包: {pkg}")

    for honk_pkg in ("luci-app-honk", "luci-lib-daeuniverse"):
        ver = pkgs.get(honk_pkg, "")
        if not ver or re.match(r"^0(\b|[~.-])", ver):
            errors.append(f"[{variant}] {honk_pkg} 版本号异常（不能为 0）: {ver!r}")

    if variant == "docker":
        for pkg in DOCKER_REQUIRED:
            if pkg not in pkgs:
                errors.append(f"[docker] manifest 缺少 Docker 必需包: {pkg}")
    else:
        for pkg in NODOCKER_FORBIDDEN:
            if pkg in pkgs:
                errors.append(f"[nodocker] manifest 意外包含禁止的 Docker 包: {pkg}")

    for pkg in GLOBAL_FORBIDDEN:
        if pkg in pkgs:
            errors.append(f"[{variant}] manifest 意外包含禁止包: {pkg}")

    nss_legacy = [p for p in pkgs if p.startswith("kmod-qca-nss-")]
    if nss_legacy:
        errors.append(f"[{variant}] manifest 意外包含旧版 NSS 模块: {', '.join(nss_legacy)}")

    # 4. Read Packages-*.txt if present
    pkg_ver_matches = sorted(asset_dir.glob(f"Packages-ax6600-{variant}-*.txt"))
    if pkg_ver_matches:
        git_info = {}
        for line in pkg_ver_matches[0].read_text(encoding="utf-8").splitlines():
            parts = line.strip().split()
            if len(parts) >= 4:
                git_info[parts[0]] = parts[3]
        variant_git_vers[variant] = git_info

if errors:
    for err in errors:
        print(f"::error::{err}", file=sys.stderr)
    sys.exit(1)

print(f"✅ 产物校验门禁全部通过（变体: {', '.join(variants)}）")

# Build markdown summary
def fmt_size(num_bytes: int) -> str:
    return f"{num_bytes / (1024 * 1024):.2f} MiB (`{num_bytes:,}` 字节)"

ref_variant = "docker" if "docker" in variant_manifests else variants[0]
ref_pkgs = variant_manifests.get(ref_variant, {})
ref_git = variant_git_vers.get(ref_variant, {})

summary_lines = [
    f"## ImmortalWrt AX6600 开源定制固件 (JDCloud RE-CS-02) — `{rev or 'custom'}`",
    f"- **源码上游**: `VIKINGYFY/immortalwrt` (`owrt` @ `{wrt_hash or 'HEAD'}`, Linux 6.18 LTS + 开源 PPE)",
    "- **默认纯开源主机路径（关闭 NSS 微码 + 多核中断/RPS 分摊）**: 默认设置 `nss-wifi.general.offload='0'`、`network.globals.packet_steering='2'` 并通过 `edma-irq-affinity` 按中断名将 `edma_rxdesc0`/`edma_txcmpl0` 动态分核至 `CPU1`/`CPU2`，同时在纯 eMMC 设备上自动禁用无用的 `ubihealthd` 自启（规避闭源收包环周期性微断流、释放约 `120 MiB` 内存并均衡四核负载）",
    "- **双版本发布（统一命名）**:",
    "  - **有 Docker 版**（`immortalwrt-ax6600-docker-*.bin`）：含 Docker / Dockerman / Compose 全家桶 + Samba4 + `partexp` + Honk + Tailscale + Carbon",
    "  - **无 Docker 版**（`immortalwrt-ax6600-nodocker-*.bin`）：不含 Docker，更轻量，完整保留 Samba4 + `partexp` + Honk + Tailscale + Carbon + 按键/网口定制",
    "- **默认主题**: `luci-theme-carbon` + `nlbwmon`（保留 `bootstrap` 兜底）",
    "- **三频出厂默认**: `2.4G` `X--X` (ch6/HE20)、`5.2G` `X` (ch36/HE160)、`5.8G` `X-` (ch149/HE80)，默认无密码、美区 US",
    "- **USB 散热风扇温控**: 内置「管控 → USB 散热风扇」（基于板载 USB 5V `GPIO 22` 开关，支持自动控制 / 强制开 / 强制关、上下限温度与生效时段；出厂默认关闭不误伤 U 盘）",
    "- **默认网口**: 2.5G 口 (`wan`) 已改为 LAN 口，第 1 个千兆口 (`lan1`) 已改为默认 WAN 口",
    "- **物理按键**: 小键短按开关 LED 屏，大键长按 3 秒熄屏并重启",
    "- **默认后台**: `192.168.2.1` / 空密码；刷机前请确认已刷扩容 GPT 分区表（`rootfs` ≥ 256 MB）",
    "",
]

if bin_rows:
    summary_lines.extend([
        "### 双版本固件清单",
        "| 版本 | 类型 | 文件名 | 大小 | SHA256 |",
        "| :---: | :---: | :--- | :---: | :--- |",
    ])
    for label, variant, img_type, fname, size, digest in bin_rows:
        summary_lines.append(f"| **{label}**（`{variant}`） | {img_type} | `{fname}` | {fmt_size(size)} | `{digest}` |")
    summary_lines.append("")

if ref_pkgs:
    kernel_str = " / ".join(
        f"`{variant_manifests[v].get('kernel', 'N/A')}`（{'有 Docker 版' if v == 'docker' else '无 Docker 版'}）"
        for v in variants
        if v in variant_manifests
    )
    pkg_counts = " / ".join(
        f"{'有 Docker 版' if v == 'docker' else '无 Docker 版'} `{len(variant_manifests[v])}` 个包"
        for v in variants
        if v in variant_manifests
    )
    summary_lines.extend([
        "### 内置核心组件版本",
        f"- **Kernel**：{kernel_str} + **Detached BTF**：`vmlinux-btf` `{ref_pkgs.get('vmlinux-btf', 'N/A')}`",
        f"- **无线驱动**：`kmod-ath11k` `{ref_pkgs.get('kmod-ath11k', 'N/A')}`（`kmod-nss-wifi-drv` `{ref_pkgs.get('kmod-nss-wifi-drv', 'N/A')}` 仅作符号依赖保留，默认停用闭源微码）",
        f"- **主题与统计**：`luci-theme-carbon` `{ref_pkgs.get('luci-theme-carbon', 'N/A')}`（`{ref_git.get('luci-theme-carbon', 'HEAD')}`）+ `nlbwmon` `{ref_pkgs.get('nlbwmon', 'N/A')}`",
        f"- **Honk 全家桶**：`honk` `{ref_pkgs.get('honk', 'N/A')}` + `luci-app-honk` `{ref_pkgs.get('luci-app-honk', 'N/A')}` + `luci-lib-daeuniverse` `{ref_pkgs.get('luci-lib-daeuniverse', 'N/A')}`（`{ref_git.get('daeuniverse', 'HEAD')}`）",
        f"- **Tailscale & 存储**：`tailscale` `{ref_pkgs.get('tailscale', 'N/A')}` + `luci-app-tailscale-community` `{ref_pkgs.get('luci-app-tailscale-community', 'N/A')}` + `samba4-server` `{ref_pkgs.get('samba4-server', 'N/A')}` + `wsdd2` `{ref_pkgs.get('wsdd2', 'N/A')}` + `luci-app-partexp` `{ref_pkgs.get('luci-app-partexp', 'N/A')}`（`{ref_git.get('luci-app-partexp', 'HEAD')}`）+ `luci-app-athena-led` `{ref_pkgs.get('luci-app-athena-led', 'N/A')}`",
        f"- **系统与网络**：`firewall4` `{ref_pkgs.get('firewall4', 'N/A')}` + `fullconenat-sonic` `{ref_pkgs.get('fullconenat-sonic', 'N/A')}` + `odhcpd-ipv6only` `{ref_pkgs.get('odhcpd-ipv6only', 'N/A')}` + `openssl-util` `{ref_pkgs.get('openssl-util', 'N/A')}`",
    ])
    if "docker" in variant_manifests:
        dp = variant_manifests["docker"]
        summary_lines.append(
            f"- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `{dp.get('dockerd', 'N/A')}` + `docker` `{dp.get('docker', 'N/A')}` + `docker-compose` `{dp.get('docker-compose', 'N/A')}` + `tini` `{dp.get('tini', 'N/A')}` + `luci-app-dockerman` `{dp.get('luci-app-dockerman', 'N/A')}`"
        )
    summary_lines.append(f"- **安装包总数**：{pkg_counts}")

body_text = "\n".join(summary_lines) + "\n"

if body_out:
    out_path = Path(body_out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(body_text, encoding="utf-8")
    print(f"✅ 已生成 Release 摘要文件: {out_path}")

step_summary = os.environ.get("GITHUB_STEP_SUMMARY", "")
if step_summary:
    with open(step_summary, "a", encoding="utf-8") as fh:
        fh.write(body_text)
PY_VERIFY
