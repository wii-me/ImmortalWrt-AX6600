# 更新日志（CHANGELOG）

记录 `wii-me/ImmortalWrt-AX6600`（京东云雅典娜 AX6600 / RE-CS-02 / Linux 6.18 + PPE 开源定制固件）的每次公开云编译版本、上游源码变化与内置插件版本。

---

## 2026-12-19 — `ax6600-20261219_2132-r0-beb809b`

- **Release Tag**：`ax6600-20261219_2132-r0-beb809b`
- **Factory 镜像**：`immortalwrt-ax6600-jdcloud_re-cs-02-20261219_2132-squashfs-factory.bin`（`113.39 MiB` / `118,895,118` 字节，SHA256：`47a2ba70a7ff90f7cb4094d89e6b3743d02f91ccd81dbc00c04a567dc6709413`）
- **Sysupgrade 镜像**：`immortalwrt-ax6600-jdcloud_re-cs-02-20261219_2132-squashfs-sysupgrade.bin`（`113.10 MiB` / `118,589,712` 字节，SHA256：`37d12b861db7978c5da976bb0e56c25de73b184f2f749b9f74c5af75c2ef6117`）
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `beb809b`（对比 `8207f64` 新增 `24` 个提交）
- **CI 构建**：Workflow Run `#50493396953`（耗时 `31m46s`）

### 为什么值得更新 & 上游核心改动与驱动亮点
- **Qualcomm AX PPE AQM 线程负载修正（`5b1dcdc`）**：`qca_ppe_scheduler.c` 中的 `ppe_aqm_thread` 改为 `TASK_IDLE` 配合 `schedule_hrtimeout_range()` 休眠，消除监控队列时系统 Load Average 虚高 +1 的问题，并提升线程停止响应速度。
- **PPE QoS 端口归属校验（`fd8b11c`）**：`qca-ppe-qos`（`20261218-r1`）仅对由 `qca-ppe` 驱动接管的端口启用分类过滤，避免级联交换端口误配置。
- **IPQ60xx / `ath11k` 三频射频槽位固化（`8fec9bd`、`44495a9`、`c7f1f33`）**：`kmod-ath11k`（`6.18.67.7.2-r81`）与 `wifi-scripts`（`1.0-r30`）依据设备树物理路径与板级射频顺序固定 `AHB0` / `AHB1` / `PCIe0` 索引，防止驱动重载后无线接口顺序漂移。
- **Firewall4 无线设备 uevent 匹配修复（`f3b18bd`）**：`firewall4`（`2026.11.08~3722eadc-r7`）修复多行 sysfs `uevent` 下 `DEVTYPE=wlan` 正则失效的问题，确保无线射频重载后流表链接监听正确刷新。
- **IPv6 流表卸载保留与 `odhcpd` 更新（`9bab7cd`、`7c03c44`）**：`odhcpd-ipv6only` 更新至 `2026.12.18~751c0aeb-r1`，NDP 中继探测改用 `NTF_USE` 触发邻居解析，不再临时插删 `/128` 主机路由，避免破坏活跃 IPv6 流表硬件/软件卸载。
- **Kconfig 增量刷新（`8cfdd7f`）**：同步刷新 Linux `6.18.67` 目标内核配置增量。

### 内置核心组件版本
- **Kernel**：`6.18.67~ebabf6a377f8b015e3ffbcb588591c28-r1` + **Detached BTF**：`vmlinux-btf` `6.18.67-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.67.7.2-r81`
- **默认主题与统计**：`luci-theme-carbon` `1.2.4-r1`（`dd8498e`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta7-r1` + `luci-app-honk` `26.329.50963~2feceac` + `luci-lib-daeuniverse` `26.329.50963~2feceac`
- **Tailscale**：`tailscale` `1.106.4-r1` + `luci-app-tailscale-community` `26.349.10252~5ee584a`
- **Docker、Samba4 与存储**：`dockerd` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `luci-app-dockerman` `26.349.10252~5ee584a` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `1.0-r20260610`
- **网络与防火墙**：`firewall4` `2026.11.08~3722eadc-r7` + `odhcpd-ipv6only` `2026.12.18~751c0aeb-r1` + `qca-ppe-qos` `20261218-r1`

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
