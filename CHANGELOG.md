# 更新日志（CHANGELOG）

记录 `wii-me/ImmortalWrt-AX6600`（京东云雅典娜 AX6600 / RE-CS-02 / Linux 6.18 + PPE 开源定制固件）的每次公开云编译版本、上游源码变化与内置插件版本。

---

## 2026-12-18 — `ax6600-20261218_0118-r0-8207f64`（首个公开版）

- **Release Tag**：`ax6600-20261218_0118-r0-8207f64`
- **Factory 镜像**：`immortalwrt-ax6600-jdcloud_re-cs-02-20261218_0118-squashfs-factory.bin`（`106.54 MiB` / `111,714,406` 字节，SHA256：`d79cb1fc29510c3bd8a0c6dc3f83605aa15dfb98688633cc46ce813bb4b38772`）
- **Sysupgrade 镜像**：`immortalwrt-ax6600-jdcloud_re-cs-02-20261218_0118-squashfs-sysupgrade.bin`（`106.22 MiB` / `111,380,752` 字节，SHA256：`34be08b4f1aec1acc16984bb4156ac7f7506bb51743eacc0dbf5bffad247faa1`）
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `8207f64`
- **CI 构建**：Workflow Run `#50111768137`（4 核公开构建机命中多级热缓存耗时 `26m33s`）

### 核心更新与架构亮点
- **Linux 6.18 LTS + 开源 PPE**：移除闭源高发热 NSS，原生集成 QCA8081 2.5G 口时钟修复与 SONiC FullCone NAT1。
- **外置精确 BTF（适配 6 MiB HLOS 分区上限）**：内核保留完整 DWARF，编译期由 `pahole` 提取生成 `vmlinux-btf` (`6.18.67-r1`) 放置于 `/usr/lib/debug/boot/vmlinux`，既不撑爆雅典娜 `0:HLOS` 6 MiB 内核分区，又让 `honk` eBPF 零误差运行；开启 `1024K SquashFS` 压缩。
- **三频 Wi-Fi 免 DFS 开箱修复**：修正 `mac80211.uc` 默认信道，`2.4G` 固定 ch6/HE20、`5.2G` 固定 ch36/HE160、`5.8G` 固定 ch149/HE80（避开 100–144 DFS 雷达信道，美区 `US`，保留配置升级不覆盖用户设置）。
- **物理按键定制**：小键（`BTN_1`）短按带防抖开关雅典娜 LED 点阵屏；大键（`wps`）长按 3 秒熄屏提示并重启路由器。
- **开箱体验与资产保护**：默认主题 `luci-theme-carbon` + `nlbwmon`、默认后台 `192.168.2.1`、默认禁用 `flow_offloading` 兼容 `honk`、Docker 日志轮转 + 每周日 04:00 eMMC `fstrim`、`zram-swap`、`vm.min_free_kbytes=16384`。

### 内置核心组件版本
- **Kernel**：`6.18.67~8e802e300d4a3b54ef34eceaaa1e1c6f-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.67.7.2-r77`
- **默认主题与统计**：`luci-theme-carbon` `1.2.4-r1`（`dd8498e`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta7-r1` + `luci-app-honk` `26.329.50963~2feceac` + `luci-lib-daeuniverse` `26.329.50963~2feceac` + `vmlinux-btf` `6.18.67-r1`
- **Tailscale**：`tailscale` `1.106.4-r1` + `luci-app-tailscale-community` `26.349.10252~5ee584a`
- **Docker 与存储**：`dockerd` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `luci-app-dockerman` `26.349.10252~5ee584a` + `luci-app-partexp` `2.0.5-r20260318` + `luci-app-athena-led` `1.0-r20260610`
