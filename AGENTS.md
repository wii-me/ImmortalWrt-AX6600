# AI Agent Guardrails for `wii-me/ImmortalWrt-AX6600`

When modifying, building, verifying, or auditing firmware and configs for this repository, strictly follow every rule below.

## 1. Public Repo Secret-Safety Gate (Non-Negotiable)
- **Public Repository**: `wii-me/ImmortalWrt-AX6600` is a **PUBLIC** repository (`isPrivate: false`).
- **Forbidden Personal Files & Secrets**: NEVER create, stage, or commit `files/etc/config/wireless` (contains personal Wi-Fi PSKs), `files/etc/crontabs/root`, Bark device keys, router/SSH passwords, proxy node URIs, subscription URLs, WAN IPs, or personal domains.
- **Pre-Push Verification**: Before every `git push` or release update:
  1. Assert `test ! -e files/etc/config/wireless && test ! -e files/etc/crontabs/root`.
  2. Scan modified/staged files to confirm zero passwords, personal SSIDs, Bark keys, proxy URIs, or private domains/IPs are present.

## 2. Upstream & Architecture Rules (`Config/`, `Scripts/`, `files/`)
- **Upstream Source**: Track `https://github.com/VIKINGYFY/immortalwrt.git` (`owrt` branch, Linux 6.18 LTS + open-source Qualcomm PPE + `firewall4` + `apk`).
- **No Inline Shell `$` Variables in `Build/Prepare`**: Always keep `honk` prebuilt tarball download/SHA256/extract in standalone `package/daeuniverse/honk/prepare-honk.sh` (invoked by `honk/Makefile`) and preserve `RSTRIP:=:` and `STRIP:=:` so embedded eBPF ELF sections stay intact.
- **Preserve `luci.mk` Git Versioning**: Do NOT delete `package/daeuniverse/.git` in `Scripts/Packages.sh` so `luci-app-honk` and `luci-lib-daeuniverse` get proper non-`0` `YY.DDD.SSSSS~<hash>` versions.
- **Tri-Band Wi-Fi First-Boot Fix (`Scripts/Settings.sh`)**: Preserve the `mac80211.uc` channel/bandwidth/SSID patch (`2G`: `X--X` ch6/HE20, `5.2G`: `X` ch36/HE160, `5.8G`: `X-` ch149/HE80, `country: US`, open `encryption: 'none'`, clearing `auto_htmode`/`channels`). Because `mac80211.uc` checks `radio_exists()`, keep-settings upgrades are never overwritten.
- **USB Fan Thermal Control (`files/`)**: Preserve the built-in `管控 → USB 散热风扇` plugin (`files/etc/config/usb-fan` defaulting to `enabled='0'` for public USB-drive safety, `files/usr/bin/usb-fan-ctrl`, `files/etc/init.d/usb-fan-ctrl`, `admin/control/usb-fan` menu, ACL, and `system/usb-fan` view) plus `chmod 755` for `usb-fan-ctrl` in CI. Keep text warning only (no automatic USB device detection).
- **Port Role Swap (`Scripts/Settings.sh`)**: Preserve the `02_network` `jdcloud,re-cs-02` patch setting `ucidef_set_interfaces_lan_wan "wan lan2 lan3 lan4" "lan1"` (2.5G `wan` physical port moves into LAN, `lan1` becomes default WAN).
- **First-Boot SSH Unbinding (`files/etc/uci-defaults/zz-99-custom-defaults`)**: Preserve clearing `dropbear.@dropbear[0]._direct`, `DirectInterface`, and `Interface` on initial flash so SSH works cleanly over Tailscale without keeping-settings overrides.
- **Default Pure Open-Source Host Path (`Scripts/Settings.sh` & `files/etc/uci-defaults/zz-99-custom-defaults`)**: Preserve setting `option offload '0'` in `package/qca-nss/nss-wifi-drv/files/nss-wifi.config` (fresh flashes) and the one-time `nss_offload_migrated` migration in `zz-99-custom-defaults` (keep-settings upgrades, runs before `S19nss-wifi`). Keep `kmod-nss-wifi-drv` present to satisfy `ath11k` symbol dependencies while stopping the closed-source `qca-nss0-retail-12.5.bin` firmware from hijacking Ethernet RX rings.
- **Multi-Core EDMA IRQ Split, All-CPU RPS & eMMC Cleanup (`files/etc/init.d/edma-irq-affinity` & `zz-99-custom-defaults`)**: Preserve `files/etc/init.d/edma-irq-affinity` (plus `chmod 755` in CI) which dynamically looks up `edma_rxdesc0` → `CPU1` and `edma_txcmpl0` → `CPU2` by IRQ name from `/proc/interrupts`, the one-time `edma_rps_migrated` migration setting `network.globals.packet_steering='2'` when unset/`'0'`, and auto-disabling unused `ubihealthd` when `/dev/ubi0` is absent (keep `ubi-utils` installed because `base-files` and `fstools` depend on it).
- **Hardware Buttons (`files/etc/rc.button/`)**:
  - `BTN_1` (`gpio71`): short press toggles `athena_led.config.enable` with 1s debounce.
  - `wps` (`gpio72`): holding >= 3s stops `athena_led` for visual feedback and runs `sync && reboot` (short press < 3s ignored).
- **Required vs Trimmed Packages**:
  - Shared config (`Config/GENERAL_AX6600.txt`) required in **both** `docker` and `nodocker`: `honk`, `luci-app-honk`, `luci-lib-daeuniverse`, `vmlinux-btf`, `v2ray-geoip`, `v2ray-geosite`, `tailscale`, `luci-app-tailscale-community`, `luci-theme-carbon`, `nlbwmon`, `luci-app-nlbwmon`, `luci-app-partexp`, `samba4-server`, `luci-app-samba4`, `wsdd2`, `luci-app-athena-led`, `fullconenat-sonic`, `dnsmasq-full`, `fstrim`, `zram-swap`.
  - `docker` variant (`Config/DOCKER_AX6600.txt`) additionally required: `dockerd`, `docker`, `docker-compose`, `tini`, `luci-app-dockerman`, `luci-i18n-dockerman-zh-cn`.
  - `nodocker` variant (`Config/NODOCKER_AX6600.txt`) additionally forbidden: `dockerd`, `docker`, `docker-compose`, `containerd`, `runc`, `tini`, `luci-app-dockerman`.
  - Trimmed / forbidden in both variants: `luci-app-openclash`, `luci-app-passwall`, `luci-app-passwall2`, `luci-app-adguardhome`, `luci-app-upnp`, `luci-app-p910nd`, `kmod-usb-printer`, `luci-app-https-dns-proxy`, `kmod-qca-nss-*`.

## 3. GitHub Actions CI Rules (`.github/workflows/ImmortalWrt-AX6600.yml`)
- **Manual / On-Demand Only**: Keep `workflow_dispatch` only (with optional `inputs.variants`: `all` [default] / `docker` / `nodocker`; no blind daily `schedule` cron).
- **Parallel Dual-Variant Release & Naming**: `prepare` locks a single upstream SHA and generates a unified `release_tag`, `build` compiles `docker` and `nodocker` in parallel, and `release` publishes all 4 `.bin` images using the permanent naming convention `immortalwrt-ax6600-docker-*` (**有 Docker 版**) and `immortalwrt-ax6600-nodocker-*` (**无 Docker 版**), along with both `Config` / `manifest` pairs, `version.buildinfo`, and unified `sha256sums.txt` into one Release. All Chinese Release notes, `CHANGELOG.md` entries, and notifications MUST consistently label them **有 Docker 版** and **无 Docker 版**.
- **Keep `pahole` & Detached `vmlinux-btf`**: Native `CONFIG_KERNEL_DEBUG_INFO_BTF=y` inflates `uImage.itb` past `jdcloud_re-cs-02`'s 6 MiB `0:HLOS` limit (`7.34 MiB > 6.00 MiB`). Keep `CONFIG_KERNEL_DEBUG_INFO=y`, `CONFIG_KERNEL_DEBUG_INFO_REDUCED=n`, `CONFIG_KERNEL_DEBUG_INFO_BTF=n`, and build detached `/usr/lib/debug/boot/vmlinux` via `pahole --btf_encode_detached` inside `daeuniverse/vmlinux-btf`.
- **Versioned Releases (Keep Latest 3)**: Releases publish tag `ax6600-<YYYYMMDD_HHMM>-r0-<hash>` including `version.buildinfo` and prune releases/tags older than the latest 3 versions. Always resolve the latest tag dynamically with `gh release list -R wii-me/ImmortalWrt-AX6600 -L 1 --json tagName -q '.[0].tagName'`.

## 4. Mandatory Post-Build Release Verification
Before delivering any build:
1. Download assets to `dist/` and verify `sha256sum -c sha256sums.txt` exits `0` across all 4 `.bin` images (both `docker` and `nodocker`).
2. Verify all `.bin` sizes stay safe for expanded `rootfs` partitions (>= 256 MB).
3. Parse both `*-docker.manifest` and `*-nodocker.manifest` and assert all shared required packages are present (with non-`0` `luci-app-honk` / `luci-lib-daeuniverse` versions), `docker` packages exist in `docker` and are absent in `nodocker`, and all trimmed packages are absent in both.
4. Confirm both `Config-ax6600-docker-*.txt` and `Config-ax6600-nodocker-*.txt` contain `CONFIG_KERNEL_DEBUG_INFO=y`, `# CONFIG_KERNEL_DEBUG_INFO_BTF is not set`, and `CONFIG_TARGET_SQUASHFS_BLOCK_SIZE=1024`.
5. Never automatically log into or flash user routers.
