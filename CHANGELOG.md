# 更新日志（CHANGELOG）

记录 `wii-me/ImmortalWrt-AX6600`（京东云雅典娜 AX6600 / RE-CS-02 / Linux 6.18 + PPE 开源定制固件）的每次公开云编译版本、上游源码变化与内置插件版本。

---

## 2026-12-18 — `ax6600-20261218_0428-r0-8207f64`（首个公开正式版）

- **Release Tag**：`ax6600-20261218_0428-r0-8207f64`
- **Factory 镜像**：`immortalwrt-ax6600-jdcloud_re-cs-02-20261218_0428-squashfs-factory.bin`（`113.37 MiB` / `118,878,910` 字节，SHA256：`51aeed23cc78e0b0bd11bd455d10e7dd1d9fa9d26b574799210cf3b37cf2c8fa`）
- **Sysupgrade 镜像**：`immortalwrt-ax6600-jdcloud_re-cs-02-20261218_0428-squashfs-sysupgrade.bin`（`113.03 MiB` / `118,518,032` 字节，SHA256：`c071b53c72f5178b86494e065ff635340c6835c23e7726958568910d1721ccd2`）
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `8207f64`
- **CI 构建**：Workflow Run `#50149663786`（耗时 `36m37s`）

### 核心特性与定制亮点
- **Linux 6.18 LTS + 开源 PPE**：集成开源 Qualcomm PPE、Flowtable、QCA8081 2.5G 口时钟修复与 SONiC FullCone NAT1，兼顾低温运行与高速转发。
- **Honk eBPF + 外置 BTF**：内置 `honk` 与独立外置 `vmlinux-btf`（`6.18.67-r1`），既适配雅典娜 6 MiB 内核分区限制，又能零误差运行 eBPF 透明代理；开启 `1024K SquashFS` 高压缩。
- **Samba4 局域网共享全家桶**：集成 `samba4-server` (`4.24.5-r3`)、`luci-app-samba4`（中文界面）与 `wsdd2`（Windows 网络邻居自动发现），配合 `partexp` 可将 128 GB 板载 eMMC 剩余空间或 USB 存储共享为局域网 SMB 盘。
- **三频 Wi-Fi 免 DFS 开箱配置**：`2.4G` → `X--X`（ch6 / HE20）、`5.2G` → `X+`（ch36 / HE160）、`5.8G` → `X`（ch149 / HE80，避开 100–144 DFS 雷达信道），默认无密码、美区 `US`（仅首次生成无线配置生效，保留配置升级绝不覆盖）。
- **默认网口角色互换（2.5G 改 LAN + LAN1 改 WAN）**：2.5G 网口（`wan` 物理口）默认划入 `br-lan` 作为内网 LAN 口，第 1 个千兆口（`lan1`）设为默认 WAN 拨号口。
- **物理按键与开箱保护**：小键（`BTN_1`）短按防抖开关 LED 点阵屏，大键（`wps`）长按 3 秒熄屏并重启；默认 `luci-theme-carbon` + `nlbwmon`、默认后台 `192.168.2.1`、Docker 日志轮转 + 每周日 04:00 eMMC `fstrim`、`zram-swap` 与 TCP BBR。

### 内置核心组件版本
- **Kernel**：`6.18.67~8e802e300d4a3b54ef34eceaaa1e1c6f-r1` + **Detached BTF**：`vmlinux-btf` `6.18.67-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.67.7.2-r77`
- **默认主题与统计**：`luci-theme-carbon` `1.2.4-r1`（`dd8498e`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta7-r1` + `luci-app-honk` `26.329.50963~2feceac` + `luci-lib-daeuniverse` `26.329.50963~2feceac`
- **Tailscale**：`tailscale` `1.106.4-r1` + `luci-app-tailscale-community` `26.349.10252~5ee584a`
- **Docker、Samba4 与存储**：`dockerd` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `luci-app-dockerman` `26.349.10252~5ee584a` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318` + `luci-app-athena-led` `1.0-r20260610`
