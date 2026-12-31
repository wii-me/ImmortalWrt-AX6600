# ImmortalWrt-AX6600 (JDCloud RE-CS-02 / 京东云雅典娜 AX6600)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Target](https://img.shields.io/badge/Target-JDCloud_AX6600_(IPQ6010)-orange)
![Kernel](https://img.shields.io/badge/Kernel-Linux_6.18_LTS_(PPE)-green)
![AI Managed](https://img.shields.io/badge/Maintained_by-AI_Agent-purple)
[![GitHub Release](https://img.shields.io/github/v/release/wii-me/ImmortalWrt-AX6600?label=Release)](https://github.com/wii-me/ImmortalWrt-AX6600/releases)

基于源头上游 [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt)（`owrt` 分支，**Linux 6.18 LTS + 开源 Qualcomm PPE + SONiC FullCone NAT1 + `firewall4` + `apk`**）构建的 **京东云无线宝雅典娜 AX6600（RE-CS-02 / IPQ6010 / 1GB RAM / eMMC）** 定制开源固件仓库。

面向 **日常高稳定路由 + Honk (eBPF 透明代理) + Tailscale + IPv6 三模开关 + USB 散热风扇温控 + 轻量 Docker + Samba4 共享盘 + Carbon 现代主题** 深度整合，并结合雅典娜平台调优了纯开源主机路径（默认关闭闭源 NSS 微码）、eMMC 寿命保护与三频免 DFS 出厂信道。

> [!NOTE]
> **本项目由 AI 全流程托管与智能判断升级**
> - **AI 全流程自动维护**：每日自动巡检源头上游源码，结合雅典娜纯开源主机路径按实际价值评估是否值得升级（跳过无关机型与低收益变动，避免频繁空编），按需触发 GitHub Actions 云编译、校验产物完整性与包清单、自动撰写中文更新日志并同步更新 [Releases](https://github.com/wii-me/ImmortalWrt-AX6600/releases) 与 [CHANGELOG.md](CHANGELOG.md)。
> - **仅跟踪底层固件上游**：日常仅检查 [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt)（`owrt` 分支）的新增提交，不因插件单独更新而盲目空编；确认值得升级触发编译时，会自动同步拉取最新 `luci-theme-carbon`、`honk`、`tailscale` 与 `luci-app-partexp` 一并构建。
> - **安全与边界约束**：AI 严格遵守 [AGENTS.md](AGENTS.md) 中的公开仓库防泄密与校验门禁，仓库不含任何个人无线密码、定时任务、推送密钥或节点配置；AI 仅负责固件构建与发布，**绝不自动登录或刷写任何路由器设备**。

> [!WARNING]
> **刷机与分区扩容红线（刷机前必读）**
> - **原厂 60 MB 分区红线**：雅典娜原厂双系统 `rootfs` 分区仅 **60 MB**；每次 Release 均并行提供 **有 Docker 版**（`-docker-`，约 **`117 MiB`**）与 **无 Docker 版**（`-nodocker-`，约 **`59.5 MiB`**，保留 Samba4 + `partexp` + Honk + Tailscale + Carbon + USB 散热风扇）。由于无 Docker 版也已贴近 60 MB 临界点，**两个版本均强烈建议在扩容后的分区表（`rootfs ≥ 256 MB`）上刷入**（有 Docker 版严禁刷入未扩容的 60 MB 原厂分区，会溢出变砖）。
> - **正确刷入顺序**：首次刷入请先刷入不死 U-Boot 与**扩容 GPT 分区表**（确保目标 `rootfs` 分区 **≥ 256 MB**，推荐 512 MB / 1 GB / 2 GB），再通过 U-Boot 刷入对应版本的 `*-squashfs-factory.bin`。已在本套固件上运行的设备日常升级请上传 `*-squashfs-sysupgrade.bin` 并核对 `sha256sums.txt`。
> - **Docker / Samba4 数据存放红线**：OpenWrt 的 `sysupgrade` 保留配置升级会重新格式化内部 `/overlay`。**务必先使用系统内置的「分区扩容（`partexp`）」将 64G/128G 板载 eMMC 剩余空间划出独立 ext4 分区**，并将 Docker 与 Samba4 数据存放在该独立分区下的目录，切勿直接放在 `/overlay` 中。
> - **免责声明**：刷机存在变砖、失联等固有风险，请在有线直连、供电稳定及具备 U-Boot/TTL 救砖准备下操作；本项目基于 [MIT 许可证](LICENSE) 按原样提供。

## 界面预览

![ImmortalWrt AX6600 首页概览（Carbon 主题）](docs/images/luci-overview.jpg)

默认内置 `luci-theme-carbon` 主题（支持浅色/暗色模式切换及「简洁 / 专业」双视图）。上图为京东云雅典娜 AX6600 实机开机概览，直观展示默认 `lan1` WAN 口、三频免 DFS 出厂信道（现已更新默认 SSID 为 `X--X` / `X` / `X-`）以及 2G 扩容分区下仅占约 `5%` 的系统存储空间。

---

## 一、固件特性与默认配置

### 版本区分与命名规则
每次发布均并行提供 **有 Docker 版** 与 **无 Docker 版** 两个版本，后续所有自动编译版本均保持此统一命名规则（两个版本可勾选保留配置互相平滑切换）：

| 版本名称 | 固件文件名规则 | 镜像体积 | 包含组件 |
| :--- | :--- | :---: | :--- |
| **有 Docker 版** | `immortalwrt-ax6600-docker-*.bin` | 约 `117 MiB` | Honk + Tailscale + IPv6 开关 + USB 散热风扇 + Carbon + Samba4 + `partexp` + **Docker / Compose / Dockerman** |
| **无 Docker 版** | `immortalwrt-ax6600-nodocker-*.bin` | 约 `59.5 MiB` | Honk + Tailscale + IPv6 开关 + USB 散热风扇 + Carbon + Samba4 + `partexp`（不含 Docker，更轻量） |

### 1. 硬件架构与平台调优
- **硬件平台**：Qualcomm IPQ6010（4 核 Cortex-A53 1.8 GHz / **1 GB RAM** / eMMC / QCA8081 2.5G 口），原生启用大内存模式保障高并发三频无线稳定。
- **低温开源加速**：采用 `VIKINGYFY` 开源 **Qualcomm PPE + Flowtable + SONiC FullCone NAT1**（替代高发热闭源 NSS），内置 QCA8081 2.5G 口时钟修复防止出方向丢包或掉速。在移除旧版 `kmod-qca-nss-*` 基础上，本固件同时将上游默认带入的 `kmod-nss-wifi-drv` 设为默认关闭闭源微码（`nss-wifi.general.offload='0'`，全新刷机与保留配置升级均自动一次性迁移），改走纯开源 Linux 原生 `qca-edma` + `qca-ppe` + `ath11k` 主机路径，规避闭源收包环导致的周期性隐性微断流并释放约 **`120 MiB`** 可用内存（如确有需要仍可手动改回 `'1'` 并重启）。
- **多核中断与包引导优化**：内置 `edma-irq-affinity` 开机服务按中断名动态将 `edma_rxdesc0` / `edma_txcmpl0` 从 `CPU0` 分核至 `CPU1` / `CPU2`（与 `CPU0` 无线中断隔离），并默认一次性开启全 4 核 RPS 数据包引导（`network.globals.packet_steering='2'`），在高带宽下载与 `honk` eBPF 代理并发时均衡四核负载。
- **系统稳定性与寿命保护**：开启 TCP `BBR` + `zram-swap` 提升突发抗压能力；纯 eMMC 环境下自动停用无用的 NAND `ubihealthd` 自启（保留 `ubi-utils` 满足基础包依赖）；全新刷机自动初始化每周日 `04:00` eMMC `fstrim` 维护任务，默认配置 Docker 容器日志轮转（`10m` × 3 份）延长板载闪存寿命。
- **默认禁用软件/硬件流表卸载**：出厂 `firewall` 默认保持 `flow_offloading='0'` 与 `flow_offloading_hw='0'`，确保 `honk` 的 eBPF 透明代理完整接管流量（不启用 `honk` 时可在后台随时开启）。
- **开箱远程 SSH 兼容**：首次刷机自动解除 `dropbear` 的单接口绑定（清除 `DirectInterface` / `Interface`），开箱即可配合 Tailscale 安全远程运维（保留配置升级不覆盖现有设置）。

### 2. 三频 Wi-Fi 出厂配置（开箱免 DFS 踩坑）
仅在首次刷机生成初始无线配置时生效，保留配置升级绝不覆盖用户现有设定：

| 频段 | 默认 SSID | 默认密码 | 出厂默认信道 | 出厂默认频宽 | 地区码 | 说明 |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **2.4G** | `X--X` | 无密码 | `6` | `HE20` | `US` | 稳定抗干扰，物联网设备兼容佳 |
| **5.2G** | `X` | 无密码 | `36` | `HE160` | `US` | 4×4 满血 160MHz（跨 52–64 雷达信道约等 60 秒后上线；若偶发断流可降为 `HE80` 免 DFS） |
| **5.8G** | `X-` | 无密码 | `149` | `HE80` | `US` | **彻底避开 100–144 雷达信道，开机秒出信号，国行终端全兼容** |

### 3. 物理按键与网口默认布局
- **网口默认角色（2.5G 口改 LAN + LAN1 改 WAN）**：首次刷机默认将 2.5G 网口（`wan` 物理口）划入 `br-lan` 作为内网 LAN 口，将第 1 个千兆口（`lan1`）设为默认 WAN 拨号口（即 **LAN**：2.5G 口 + `lan2` + `lan3` + `lan4`；**WAN**：`lan1`）。

| 物理按键 | 触发方式 | 自定义功能 |
| :--- | :--- | :--- |
| **小键**（屏幕按键 / `BTN_1`） | 短按一下（内置 1 秒防抖） | 一键切换雅典娜 LED 点阵屏开关（与 `athena_led` UCI 配置同步） |
| **大键**（顶部主按键 / `wps`） | 长按 **3 秒**（短按忽略防误触） | 先熄灭 LED 点阵屏作为视觉反馈，随后安全 `sync && reboot` 重启路由器 |
| **重置针孔**（`reset`） | 保持原厂标准 | 短按重启，长按 ≥ 5 秒恢复出厂设置 |

### 4. 出厂默认参数与内置组件
- **管理后台**：`http://192.168.2.1`，空管理员密码（首次登录后请立即设置强密码与 Wi-Fi 加密密码），主机名 `ImmortalWrt-AX6600`。
- **默认主题**：[mrjoechen/luci-theme-carbon](https://github.com/mrjoechen/luci-theme-carbon)（苹果风毛玻璃主题 + `nlbwmon` 首页按设备实时网速，保留 `bootstrap` 兜底）。
- **Honk 透明代理**：内置外置 `vmlinux-btf`（兼顾 6 MiB 内核分区限制与完整 eBPF CO-RE 支持）、`honk` + `luci-app-honk` + `v2ray-geoip`/`geosite` + `@daeuniverse` 软件源。
- **Tailscale & IPv6 三模开关**：`tailscale` + `luci-app-tailscale-community`；集成「全开 / 仅外网 IPv6 / 彻底关闭」三模一键切换与 `honk` AAAA 联动。
- **Docker、Samba4 与存储**：`dockerd` + `docker-compose` + `luci-app-dockerman`（仅 **有 Docker 版** 内置）+ `samba4-server` + `luci-app-samba4` + `wsdd2` + `luci-app-partexp`（eMMC 独立分区扩容）+ USB/eMMC 自动挂载 + `luci-app-athena-led`（点阵屏）。
- **USB 散热风扇温控（「管控 → USB 散热风扇」）**：基于雅典娜板载 USB 5V 供电开关（`GPIO 22`），支持 **强制开风扇 / 强制关风扇 / 自动控制** 三模式锁定、上下限温度（默认 `70°C` 开 / `55°C` 关）、检测间隔（默认 `30s`）、跨天生效时间段、多传感器实时温度与启停日志。**出厂默认关闭（`enabled='0'`）**，确保 USB 口正常供电不误伤 U 盘/移动硬盘；仅接散热风扇时可手动启用（启用期间切勿接入 USB 存储设备）。

---

## 二、刷机、共享盘、Docker 与风扇温控上手

### 1. 刷机与接线速查
1. **选择镜像**：首次通过 U-Boot 刷入 `*-squashfs-factory.bin`（需先确保已刷扩容 GPT 分区表，`rootfs ≥ 256 MB`）；日常系统内升级在后台上传 `*-squashfs-sysupgrade.bin` 并核对 `sha256sums.txt`。
2. **网口接线**：全新刷机/不保留配置生效后，光猫网线插 **LAN1（第 1 个千兆口）**，电脑或主力设备建议插 **2.5G 口**。
3. **首次安全设置**：打开 `http://192.168.2.1` 登录后台后，第一时间设置管理员登录密码与三频 Wi-Fi 加密密码（如日常使用保留配置升级，原有网络与密码会保留）。

### 2. 128G eMMC 独立分区与 Samba4 共享盘
1. **划出独立分区**：进入后台 **「系统 → 分区扩容（`partexp`）」**，将板载 eMMC 剩余 100 多 GB 空间格式化并挂载为独立 `ext4` 分区（例如 `/mnt/mmcblk0pXX`）。
2. **Docker 与共享盘分目录复用**：建议在同一独立分区下分目录管理，系统升级（`sysupgrade`）时分区数据均不受影响：
   - `/mnt/mmcblk0pXX/docker`：设为 Docker 的 `data-root` 根目录；
   - `/mnt/mmcblk0pXX/share`：在 **「服务 → 网络共享（Samba4）」** 中添加为共享目录。内置 `wsdd2` 支持 Windows 网络邻居自动发现，Windows（`\\192.168.2.1`）、macOS、手机及电视盒子均可直接通过 2.5G LAN 或 Wi-Fi 读写。

### 3. Docker 内存与代理协同建议
1. **轻量容器建议**：雅典娜配备 1 GB 内存，建议所有 Docker 容器总内存控制在 **300 MB 以内**，避免高峰期内存吃紧影响无线与代理稳定性。
2. **`honk` 与 Docker 桥接协同**：在 `/etc/honk/config.dae` 的 `routing` 段中建议显式放行 `dip(100.64.0.0/10) -> direct(must)`（Tailscale）与 `dip(172.16.0.0/12) -> direct(must)`（Docker 默认网桥）。
3. **Tailscale 防火墙提示**：如果在 LuCI 点击了「自动配置防火墙」，会触发 `netifd` 重载清空 `tailscale0` 地址与策略路由表，请紧接着执行一次 `/etc/init.d/tailscale restart` 恢复子网路由。

### 4. USB 散热风扇温控（「管控 → USB 散热风扇」）
1. **硬件原理与安全前提**：通过控制雅典娜板载 USB 5V VBUS 供电开关（`GPIO 22` / `dwc3-qcom`）实现物理断电启停；**出厂默认关闭（`enabled='0'`）**，不影响正常 USB 供电。**启用期间切勿接入 U 盘、移动硬盘或其他 USB 数据设备**，仅用于控制外接 USB 散热风扇。
2. **三种锁定模式**：在后台 **「管控 → USB 散热风扇」** 页面支持实时查看多传感器温度（`CPU` + `Wi-Fi A0/A1` + `ath11k` 射频）与启停日志，并支持三模式持久化锁定（不被定时轮询覆盖）：
   - **自动控制（`auto`）**：按全机最高温度自动启停（默认 **`≥ 70°C` 开 / `≤ 55°C` 关**，每 **`30s`** 检测一次）；支持配置**生效时间段**（允许跨天，如夜间静音，时段外自动停转）。
   - **强制开风扇（`force_on`）**：立即通电并持续开启，无视温度与时间段。
   - **强制关风扇（`force_off`）**：立即断电并持续关闭，无视温度与时间段。
3. **升级保留**：该插件已原生内置于双版本固件，`/etc/config/usb-fan` 在保留配置升级（`sysupgrade`）时自动保留。

---

## 三、目录结构

```text
├── .github/
│   ├── scripts/
│   │   ├── prepare-build-host.sh          # 复用 Runner Go 与禁用 Python PGO 加速脚本
│   │   └── prepare-i2c-tools.sh           # 按需精简 i2c-tools Python 绑定
│   └── workflows/
│       └── ImmortalWrt-AX6600.yml         # 主云编译工作流（workflow_dispatch，含配置断言与保留最新 3 版 Release）
├── Config/
│   ├── IPQ60XX-WIFI-YES.txt               # 雅典娜 AX6600 (jdcloud_re-cs-02) 目标平台配置
│   ├── GENERAL_AX6600.txt                 # 双版本共享配置（BTF/eBPF、Samba4、partexp、Carbon 与 Honk）
│   ├── DOCKER_AX6600.txt                  # docker 版专属配置（dockerd / compose / dockerman）
│   └── NODOCKER_AX6600.txt                # nodocker 版精简覆盖配置（显式关闭 Docker 组件）
├── docs/
│   └── images/
│       └── luci-overview.jpg              # Carbon 主题首页状态界面预览图
├── Scripts/
│   ├── Packages.sh                        # 拉取 Carbon、partexp 与 daeuniverse，封装 honk 与 vmlinux-btf
│   └── Settings.sh                        # 设置 192.168.2.1、三频默认 SSID/信道、2.5G/LAN1 互换、默认关闭 nss-wifi offload、fstrim 与 keep.d
├── files/
│   ├── etc/
│   │   ├── apk/                           # @daeuniverse 源与签名公钥
│   │   ├── config/usb-fan                 # USB 散热风扇默认配置（出厂默认关闭 enabled='0'）
│   │   ├── init.d/edma-irq-affinity       # 开机按中断名动态分核 edma_rxdesc0/txcmpl0 至 CPU1/CPU2
│   │   ├── init.d/usb-fan-ctrl            # USB 散热风扇 procd 服务与配置重载触发器
│   │   ├── rc.button/{BTN_1,wps}          # 小键开关 LED 屏 / 大键长按 3 秒熄屏重启
│   │   ├── sysctl.d/99-ax6600-bbr.conf    # 开启 TCP BBR + fq
│   │   └── uci-defaults/zz-99-custom-defaults  # Carbon 默认主题、禁用 flow_offloading、解除 dropbear 绑定、迁移 nss-wifi offload=0 / packet_steering=2、启用 edma-irq-affinity 与 usb-fan-ctrl、停用 eMMC 无用 ubihealthd 与 Docker 日志轮转
│   ├── usr/bin/{ipv6-switch,usb-fan-ctrl} # IPv6 三模切换 & USB 散热风扇三模式温控脚本
│   └── ...                                # IPv6 开关与「管控 → USB 散热风扇」LuCI 界面、ACL 与菜单
├── AGENTS.md                              # AI 助手脱敏、编译与产物校验规范
├── CHANGELOG.md                           # 版本更新日志
├── LICENSE                                # MIT 许可证
└── README.md
```

---

## 四、致谢与上游项目

- 底层源码上游：[VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt) (`owrt`)
- AX6600 工程参考：[ones20250/Openwrt-AX6600](https://github.com/ones20250/Openwrt-AX6600)
- 默认主题：[mrjoechen/luci-theme-carbon](https://github.com/mrjoechen/luci-theme-carbon)
- Honk 引擎与 LuCI：[daeuniverse/honk](https://github.com/daeuniverse/honk)、[daeuniverse/openwrt-packages](https://github.com/daeuniverse/openwrt-packages)
- 分区扩容工具：[sirpdboy/luci-app-partexp](https://github.com/sirpdboy/luci-app-partexp)
- Tailscale LuCI：[immortalwrt/luci (`luci-app-tailscale-community`)](https://github.com/immortalwrt/luci)
