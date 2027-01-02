# 更新日志（CHANGELOG）

记录 `wii-me/ImmortalWrt-AX6600`（京东云雅典娜 AX6600 / RE-CS-02 / Linux 6.18 + PPE 开源定制固件）的每次公开云编译版本、上游源码变化与内置插件版本。

---

## 2027-01-02 — `ax6600-20270102_1903-r0-e24ca82`

- **Release Tag**：`ax6600-20270102_1903-r0-e24ca82`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `e24ca82`（对比 `b53e8d0` 新增 `21` 个提交）
- **本仓库提交**：`ef293d7`、`43270a3`、`5936e29`（多核 EDMA 中断分流、默认全核 RPS、纯 eMMC 停用 `ubihealthd` 及 CI 门禁加固）
- **CI 构建**：Workflow Run `#53288262878`（`prepare` `3s` + `build (docker)` `2h18m8s` / `build (nodocker)` `1h40m22s` 并行 + `release` `33s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20270102_1903-squashfs-factory.bin` | `117.36 MiB`（`123,057,671` 字节） | `d3e9864c8b2d99238ac6cbcbfab00beee186c84f9ed6be1c2243cd2aec4f0673` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20270102_1903-squashfs-sysupgrade.bin` | `117.04 MiB`（`122,726,672` 字节） | `7477755c659666907d7d443f014a1d772104b89f1a2527e4ac22f9695fec44b3` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20270102_1903-squashfs-factory.bin` | `59.76 MiB`（`62,662,128` 字节） | `405a2191ea96c1518eb5ae73ef6389048395c8d512b63ffba90732d359fd85cf` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20270102_1903-squashfs-sysupgrade.bin` | `59.46 MiB`（`62,351,632` 字节） | `1aa7c2b444f2740a0881617f0038dbc44bc02b1577b0a7416b77009396b3012a` |

### 为什么值得更新 & 上游核心改动与亮点
- **Linux 6.18 核心网络栈修复（`4e78fa5`）**：新增 `765-net-core-reconcile-promiscuity-after-rx-mode-sync.patch`，修复无硬件单播过滤的 DSA 端口与堆叠网络设备在同步地址后未在 RTNL 锁下重新核对混杂模式标志的缺陷，防止端口残留混杂模式及 IPv6 组播退出时无锁修改底层接口（`qca-edma`）标志，直接提升 `re-cs-02` 纯开源 `qca-edma` + DSA 多网口及桥接/`macvlan` 场景的稳定性。
- **本仓库新增多核中断分流与全核 RPS 均衡（`ef293d7`）**：新增 `edma-irq-affinity` 自启动服务按中断名将 `edma_rxdesc0` / `edma_txcmpl0` 动态绑定至 `CPU1` / `CPU2`，首次开机与保留配置升级自动启用全核 RPS（`packet_steering='2'`），并在纯 eMMC 设备上自动禁用无用的 `ubihealthd`。
- **无线与平台补丁整理及源清理（`12df48f`、`02ded72`、`2d0dcbc`、`6ba2ce5`、`e24ca82`）**：`kmod-ath11k` 同步至 `6.18.68.7.2-r95`（重组 `ath11k` / `ath11k-nss` 与 `mac80211` 卸载统计补丁结构），整理 QualcommAX 时钟与设备树补丁，移除不再使用的 `ponwrt` feed；`luci-theme-carbon` 同步至 `1.2.6-r1`（`805c26b`）。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.68~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.68~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.68-r1`
- **无线驱动**：`kmod-ath11k` `6.18.68.7.2-r95`（`kmod-nss-wifi-drv` `6.18.68.20261227-r1` 仅作符号依赖保留，默认停用闭源微码）
- **默认主题与统计**：`luci-theme-carbon` `1.2.6-r1`（`805c26b`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta8-r1` + `luci-app-honk` `26.361.23235~dc67143` + `luci-lib-daeuniverse` `26.361.23235~dc67143`（`dc67143`）
- **Tailscale & 存储**：`tailscale` `1.106.5-r1` + `luci-app-tailscale-community` `26.358.33286~d350e7c` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `20261224-r2`
- **系统与网络组件**：`firewall4` `2026.11.08~3722eadc-r9` + `fullconenat-sonic` `20261224-r1` + `luci-app-fullconenat-sonic` `20261224-r2` + `odhcpd-ipv6only` `2026.12.27~ae514db9-r1` + `openssl-util` / `libopenssl3` `3.5.10-r2`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.358.33286~d350e7c`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-29 — `ax6600-20261229_2132-r0-b53e8d0`

- **Release Tag**：`ax6600-20261229_2132-r0-b53e8d0`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `b53e8d0`（对比 `edf4fc4` 新增 `19` 个提交）
- **CI 构建**：Workflow Run `#52531396388`（`prepare` `2s` + `build (docker)` `32m10s` / `build (nodocker)` `32m11s` 并行 + `release` `1m36s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261229_2132-squashfs-factory.bin` | `117.37 MiB`（`123,070,446` 字节） | `14adf05ef47b775bc5c4fd72eeabd913856d00b44394424521cb2011de858f57` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261229_2132-squashfs-sysupgrade.bin` | `117.04 MiB`（`122,726,672` 字节） | `e37e6657a8dac1e1d3b824256d0f89549f312022d757cc9e1dd82dfaadb0d97a` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261229_2132-squashfs-factory.bin` | `59.77 MiB`（`62,673,256` 字节） | `b8aa51be53d57c4ee58b66f1aee46c0af6a32a5976ca0daac45c83cba4a5ecf2` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261229_2132-squashfs-sysupgrade.bin` | `59.46 MiB`（`62,351,632` 字节） | `4a71f8fc643060183ec11b709b82651413781840636a07681fcea9154f60331d` |

### 为什么值得更新 & 上游核心改动与驱动亮点
- **`ath11k` / `mac80211` 纯开源无线主机路径关键稳定性修复（`a642c4e`、`d134647`、`6fd6a5f`）**：`kmod-ath11k` 升级至 `6.18.68.7.2-r92`：
  - `ath11k_dp_process_rx` 在未完成完整 MSDU 时仍及时补充 RX 缓冲区防止高负载 RX 环饥饿；`ath11k_dp_process_rx_err` 为每个 REO 描述符重置 `drop` 标志，消除前包被拒误丢后续分片或描述符泄漏隐患；
  - 固件重启恢复通过 `synchronize_rcu()` 排空在途 WMI 命令并以 release/acquire 语义同步 `ATH11K_FLAG_CRASH_FLUSH`，仅在 NAPI 激活时禁用外置 IRQ 防止中断深度失衡，恢复后重置缓存发射功率上限并重新下发温控限频，设备重开时唤醒挂起队列，并修正 4-addr/EAPOL 帧封装与 AST 哈希索引；
  - 修正 HE RX MCS 空间流掩码偏移（`rx_chain_mask_shift`）、MU-PPDU 末位用户统计、AP 模式清除广播 TWT 能力位并向正确对端发送 TWT teardown。
- **Qualcomm PPE 开源转发路径修复（`6aebb51`、`b53e8d0`）**：为开启 VLAN 过滤的 PPE 端口预留空 VSI 与末行 XLT 规则以保留链路本地帧陷阱（`qca_ppe_main.c` / `qca_ppe_vlan.c`），并改进 PPE 整形上行路径与每流 VLAN 追踪。
- **`odhcpd` 升级与安全清理（`d3bf2d3`、`d15c1ce`、`234ec60`、`4a14db8`）**：`odhcpd-ipv6only` 升级至 `2026.12.27~ae514db9-r1`（底层设备变更时重建 RA 套接字）；同步 OpenWrt PR 23236 退役过时 `AF_ALG` 包并禁用 OpenSSL（`3.5.10-r2`）/ wolfSSL AF_ALG 引擎。
- **组件同步**：`luci-app-honk` / `luci-lib-daeuniverse` 同步至 `26.361.23235~dc67143`（`dc67143`），`luci-theme-carbon` 同步 `a43fe4d`（`1.2.6-r1`）；上游 `f6fd19b` 更新 `kmod-nss-wifi-drv` 至 `20261227-r1`，本固件仍默认保持 `nss-wifi.general.offload='0'` 纯开源主机路径。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.68~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.68~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.68-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.68.7.2-r92`（`kmod-nss-wifi-drv` `6.18.68.20261227-r1` 仅作符号依赖保留，默认停用闭源微码）
- **默认主题与统计**：`luci-theme-carbon` `1.2.6-r1`（`a43fe4d`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta8-r1` + `luci-app-honk` `26.361.23235~dc67143` + `luci-lib-daeuniverse` `26.361.23235~dc67143`（`dc67143`）
- **Tailscale & 存储**：`tailscale` `1.106.5-r1` + `luci-app-tailscale-community` `26.358.33286~d350e7c` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `20261224-r2`
- **系统与网络组件**：`firewall4` `2026.11.08~3722eadc-r9` + `fullconenat-sonic` `20261224-r1` + `luci-app-fullconenat-sonic` `20261224-r2` + `odhcpd-ipv6only` `2026.12.27~ae514db9-r1` + `openssl-util` / `libopenssl3` `3.5.10-r2`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.358.33286~d350e7c`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-27 — `ax6600-20261227_0600-r0-edf4fc4`

- **Release Tag**：`ax6600-20261227_0600-r0-edf4fc4`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `edf4fc4`（对比 `d71651a` 新增 `6` 个提交）
- **本仓库提交**：`d98bdea`（默认关闭 `nss-wifi-drv` 闭源微码接管，全面切换纯开源主机路径）
- **CI 构建**：Workflow Run `#52014909901`（`prepare` `2s` + `build (docker)` `24m2s` / `build (nodocker)` `22m22s` 并行 + `release` `44s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261227_0600-squashfs-factory.bin` | `117.36 MiB`（`123,057,910` 字节） | `ea1584b166764fd79db39bdc7d029883e2d837eed0d8290655cd46abc6b0490c` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261227_0600-squashfs-sysupgrade.bin` | `117.04 MiB`（`122,726,672` 字节） | `d5e6b4bb34999e895b3453177e4272d8199026ed727729828ecaf4651ba01dce` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261227_0600-squashfs-factory.bin` | `59.76 MiB`（`62,663,344` 字节） | `62ac169ab36bc632939e0a4da13a727f19303c866fb96fbfc8e10a7bcfcccbf9` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261227_0600-squashfs-sysupgrade.bin` | `59.46 MiB`（`62,351,632` 字节） | `a79f3ed98e49ea14f8c4eead57d971d7a28caf14533f9b0042690ef600c982f0` |

### 重点稳定性修复：默认关闭 `kmod-nss-wifi-drv` 闭源微码接管
- **根因说明**：上游 `VIKINGYFY/immortalwrt` 在 `ipq60xx` `DEFAULT_PACKAGES` 中默认编入 `kmod-nss-wifi-drv`（包名不含 `qca-`，绕过了早期 `kmod-qca-nss-*` 排除断言），开机默认以 `offload='1'` 启动闭源微码 `qca-nss0-retail-12.5.bin` 并接管全部以太网口 RX 收包环（`fw_ports=0x3e`）。多轮实机监测定位该路径会每 10–35 分钟触发持续 20–120 秒的隐性微断流（PPPoE 第一跳网关丢包 `1.04%–1.90%`、外部连通性同步中断，但 Linux 网卡、PPE 及 NSS 错误计数均无记录），并常驻占用约 `120 MiB` 内存。
- **修复方案**：保留 `kmod-nss-wifi-drv` 满足 `ath11k` 符号依赖，双层固化停用闭源微码：
  1. `Scripts/Settings.sh` + CI 断言将默认 `nss-wifi.config` 改为 `option offload '0'`（全新刷机直接生效）；
  2. `files/etc/uci-defaults/zz-99-custom-defaults` 新增一次性迁移 `nss_offload_migrated`（在 `S10boot`、早于 `S19nss-wifi` 执行），旧版**保留配置升级**首次开机自动迁为 `'0'`，后续用户手动改回 `'1'` 不会被覆盖。
- **实测改善效果**：关闭后连续 60 分钟全链路对比测试——四路 ICMP 丢包 `0.00%`（0/354）、应用层 DNS 与海外探测 `0.00%` 失败（0/119）、外部 Tailscale 探活 `0.00%` 失败（0/237，延迟中位数降约 `14 ms`）、异常事件从 `14–18` 次降至 **`0`** 次，可用内存从 `375–398 MiB` 提升至 **`482–511 MiB`**（释放约 **`120 MiB`**）。

### 上游核心改动（`d71651a` → `edf4fc4`，新增 `6` 个提交）
- **`824a48b`**：Qualcomm PPE PPPoE 在遇到不支持的转发路径时优雅回退至软件转发（仅对 `EOPNOTSUPP` 回退，保留其他错误）。
- **`edf4fc4` / `f9a168a` / `b7784d9` / `9676ba3`**：`luci-app-router-tool` 修复复用以太网 WAN 口配对、多 WAN 预设一致性及 DHCP 池/标量 WAN 区域识别（同步保留 `ad18cd1` 等上游提交）。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.68~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.68~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.68-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.68.7.2-r90`（`kmod-nss-wifi-drv` `6.18.68.20261221-r1` 仅作符号依赖保留，默认停用闭源微码）
- **默认主题与统计**：`luci-theme-carbon` `1.2.6-r1`（`987f016`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta8-r1` + `luci-app-honk` `26.358.65972~e28378f` + `luci-lib-daeuniverse` `26.358.65972~e28378f`（`e28378f`）
- **Tailscale & 存储**：`tailscale` `1.106.5-r1` + `luci-app-tailscale-community` `26.358.33286~d350e7c` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `20261224-r2`
- **系统与网络组件**：`firewall4` `2026.11.08~3722eadc-r9` + `fullconenat-sonic` `20261224-r1` + `luci-app-fullconenat-sonic` `20261224-r2`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.358.33286~d350e7c`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-26 — `ax6600-20261226_2131-r0-d71651a`

- **Release Tag**：`ax6600-20261226_2131-r0-d71651a`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `d71651a`（对比 `810e8ba` 新增 `14` 个提交）
- **CI 构建**：Workflow Run `#51954751027`（`prepare` `3s` + `build (docker)` `30m5s` / `build (nodocker)` `31m21s` 并行 + `release` `40s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261226_2131-squashfs-factory.bin` | `117.35 MiB`（`123,055,370` 字节） | `93cdfb316e4dddb8f0eb4773449edf813ae9f58615ad9eaeb9713dc768bc4187` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261226_2131-squashfs-sysupgrade.bin` | `117.04 MiB`（`122,726,672` 字节） | `3e68dcc05df33bbbed3a33059475f88110e61f70fa9df9e378e13ea58d8da4cc` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261226_2131-squashfs-factory.bin` | `59.76 MiB`（`62,661,664` 字节） | `54f3832ce1ff47f20064540006f787616fb56f3e9455b72f5ace48d2eb0b43a1` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261226_2131-squashfs-sysupgrade.bin` | `59.46 MiB`（`62,351,632` 字节） | `42342ad9714e06dc6cdb8edaae71bf6865c9af534d5e79824771930cce309f83` |

### 为什么值得更新 & 上游核心改动与驱动亮点
- **JDCloud RE-CS-02 QCA8075 PHY Package MDIO 基地址修复（`254ac74`）**：修正 `target/linux/qualcommax/dts/ipq6010-re-cs.dtsi` 中 `ethernet-phy-package` 节点地址（`0` → `24`、`reg = <24>`），精准匹配覆盖 PHY `24..27` 的 MDIO 物理地址。
- **Qualcomm AX / IPQ60xx 设备树与校准源同步（`8a4e9b8`、`d2f83a2`）**：同步更新 `ipq60xx` 校准偏移与 Qualcomm AX MAC 别名/NVMEM 引用规范（JDCloud RE-CS-02 无线校准源与 MAC 偏移保持不变）。
- **主题同步更新**：自动拉取 `luci-theme-carbon` `1.2.6-r1`（`987f016`）。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.68~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.68~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.68-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.68.7.2-r90`
- **默认主题与统计**：`luci-theme-carbon` `1.2.6-r1`（`987f016`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta8-r1` + `luci-app-honk` `26.358.65972~e28378f` + `luci-lib-daeuniverse` `26.358.65972~e28378f`
- **Tailscale & 存储**：`tailscale` `1.106.5-r1` + `luci-app-tailscale-community` `26.358.33286~d350e7c` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `20261224-r2`
- **系统与网络组件**：`firewall4` `2026.11.08~3722eadc-r9` + `fullconenat-sonic` `20261224-r1` + `luci-app-fullconenat-sonic` `20261224-r2`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.358.33286~d350e7c`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-25 — `ax6600-20261225_2131-r0-810e8ba`

- **Release Tag**：`ax6600-20261225_2131-r0-810e8ba`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `810e8ba`（对比 `0205d97` 新增 `24` 个提交）
- **CI 构建**：Workflow Run `#51792764755`（`prepare` `3s` + `build (docker)` `24m29s` / `build (nodocker)` `29m13s` 并行 + `release` `35s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261225_2131-squashfs-factory.bin` | `117.35 MiB`（`123,054,930` 字节） | `d494c1685c89c67d0a05ba5968263cc2e156e341c4fc39a1f7f2decb68b3681d` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261225_2131-squashfs-sysupgrade.bin` | `117.04 MiB`（`122,726,672` 字节） | `2f7a422d6c35b52cf6d0c7eb8b55f3fdb0e16a83a9b4dd810896060a72b15a84` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261225_2131-squashfs-factory.bin` | `59.76 MiB`（`62,659,744` 字节） | `5bde94cdcb693e516ab431a66c77a5be7ddac8f8606f2177e304ddbcc1f97932` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261225_2131-squashfs-sysupgrade.bin` | `59.46 MiB`（`62,351,632` 字节） | `cc9ebcd8c87521f62b23c0f7e8f869f8cc91288a0106240f959c74097081ecb7` |

### 为什么值得更新 & 上游核心改动与驱动亮点
- **IPQ6018 / `ath11k` 国家码与多射频隔离修复（`31ac931`、`b7b1956`、`c58511b`、`2326109`、`0c9c66b`、`fe623cd`、`5dab4cf`）**：`kmod-ath11k` 升级至 `6.18.68.7.2-r90`、`wifi-scripts` 升级至 `1.0-r33`：
  - 恢复未编入 `ath.ko` 时的 `ATH_USER_REGD` 支持，确保 IPQ6018 集成无线固件能够正常接收并应用国家码提示（如 `US`）；
  - 按 `wiphy` 与多射频索引作用域发送 `hostapd`/国家码及发射功率配置，更改某频段功率或国家码不会误重置同芯片其他射频，国家码切换后自动清理失效 AP。
- **Firewall4 + SONiC FullCone 原子规则修复（`8a58416`、`c440dcc`）**：`firewall4` 升级至 `2026.11.08~3722eadc-r9`，`fullconenat-sonic`（`20261224-r1`）将默认初始化脚本迁至后端包体，并将 `fw4` FullCone 规则改为原子应用。
- **雅典娜 LED、CPU 调频与温度汇报优化（`29fe7a0`、`210c0cf`、`79030ec`）**：`luci-app-athena-led` 升级至 `20261224-r2`，完善首次安装初始化与参数校验；`autocore`（`20261224-r1`）与 `cpufreq`（`20261224-r2`）简化 CPU/温度汇报并拦截冲突的共享调频器配置。
- **主题与 Honk LuCI 更新**：`luci-theme-carbon` 升级至 `1.2.6-r1`（`fb6436c`），`luci-app-honk` / `luci-lib-daeuniverse` 同步至 `26.358.65972~e28378f`。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.68~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.68~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.68-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.68.7.2-r90` + `wifi-scripts` `1.0-r33`
- **默认主题与统计**：`luci-theme-carbon` `1.2.6-r1`（`fb6436c`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta8-r1` + `luci-app-honk` `26.358.65972~e28378f` + `luci-lib-daeuniverse` `26.358.65972~e28378f`
- **Tailscale & 存储**：`tailscale` `1.106.5-r1` + `luci-app-tailscale-community` `26.358.33286~d350e7c` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `20261224-r2`
- **系统与网络组件**：`firewall4` `2026.11.08~3722eadc-r9` + `fullconenat-sonic` `20261224-r1` + `luci-app-fullconenat-sonic` `20261224-r2` + `autocore` `20261224-r1` + `cpufreq` `20261224-r2`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.358.33286~d350e7c`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-24 — `ax6600-20261224_2131-r0-0205d97`

- **Release Tag**：`ax6600-20261224_2131-r0-0205d97`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `0205d97`（合并 OpenWrt 主线至 `717aa637c7f`，对比 `97016a2` 新增 `331` 个提交）
- **CI 构建**：Workflow Run `#51595300934`（`prepare` `5s` + `build (docker)` `58m54s` / `build (nodocker)` `49m31s` 并行 + `release` `1m14s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261224_2131-squashfs-factory.bin` | `117.36 MiB`（`123,059,374` 字节） | `b7f72380f40cc6fa77129d609d39df2355be457a960e3f44a033f705f799137b` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261224_2131-squashfs-sysupgrade.bin` | `117.04 MiB`（`122,726,672` 字节） | `bcd64bacd3a8f002fa75d0cd19ae42b6961d614fe5841c8b9e6fa47a8892349a` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261224_2131-squashfs-factory.bin` | `59.76 MiB`（`62,659,132` 字节） | `ff255df7d253aef59ec07e080e245d8ed095847055ea39f5bf972311ec27919c` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261224_2131-squashfs-sysupgrade.bin` | `59.46 MiB`（`62,351,632` 字节） | `e71b7ac71a6490556f0966642194949dd3a630e8e1d3c5238b84a2fa6ade741e` |

### 为什么值得更新 & 上游核心改动与驱动亮点
- **Linux 内核升级至 `6.18.68` & 外置 BTF 同步**：内核与 `vmlinux-btf` 同步升级至 `6.18.68-r1`（保持 `CONFIG_KERNEL_DEBUG_INFO_BTF=n` + `pahole` 外置 BTF，确保安全放进 6 MiB HLOS 分区），并合入 Netfilter Flowtable 清理竞态修复（`e8dd3e1`）。
- **QCA8081 端口修复与 IPQ60xx PPE / EDMA 优化**：合入 QCA8081 端口出向异常修复（`4aa9595`）、IPQ60xx port 5 UNIPHY1 SGMII 时钟保持（`0a128f4`），以及 `qca_ppe` / `qca_edma` 硬件 GSO 切片、整形下行聚合帧链表与独立口 L3/PPPoE 转发等多项改进（`5a8ea31`、`b29392a`、`7a17c6a`、`3384133`、`9777f6a`），并重构统一 QualcommAX 补丁序列。
- **PPE QoS 全面升级**：`qca-ppe-qos`（`20261224-r4`）与 `luci-app-qca-ppe-qos`（`20261224-r5`）支持独立 Wi-Fi 策略、AX 硬件整形与实时状态展示。
- **安全与基础网络组件升级**：`dropbear` 升级至 `2026.95-r2`（新增 ECC P-521 曲线支持）、`ca-certificates` 升级至 `20261130-r1`、`dnsmasq-full` 升级至 `2.93-r28`（修复重载返回值与回环解析），并包含 `hostapd` 关联清理与 `glibc`（`release/2.44/master`）更新。
- **内置应用同步焕新**：自动拉取 `honk` `0.1.0_beta8-r1`（`cfed668`）、`tailscale` `1.106.5-r1`（`d350e7c`）与 `luci-theme-carbon` `1.2.5-r1`（`00c9b01`）。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.68~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.68~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.68-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.68.7.2-r85`
- **默认主题与统计**：`luci-theme-carbon` `1.2.5-r1`（`00c9b01`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta8-r1` + `luci-app-honk` `26.358.03613~cfed668` + `luci-lib-daeuniverse` `26.358.03613~cfed668`
- **Tailscale & 存储**：`tailscale` `1.106.5-r1` + `luci-app-tailscale-community` `26.358.33286~d350e7c` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `1.0-r20260610`
- **系统与网络组件**：`qca-ppe-qos` `20261224-r4` + `luci-app-qca-ppe-qos` `20261224-r5` + `dropbear` `2026.95-r2` + `dnsmasq-full` `2.93-r28` + `ca-certificates` `20261130-r1` + `firewall4` `2026.11.08~3722eadc-r7` + `odhcpd-ipv6only` `2026.12.18~751c0aeb-r1`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.358.33286~d350e7c`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-21 — `ax6600-20261221_2131-r0-97016a2`

- **Release Tag**：`ax6600-20261221_2131-r0-97016a2`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `97016a2`（对比 `4eb6bce` 新增 `27` 个提交）
- **CI 构建**：Workflow Run `#50811721967`（`prepare` `3s` + `build (docker)` `28m42s` / `build (nodocker)` `36m42s` 并行 + `release` `31s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261221_2131-squashfs-factory.bin` | `113.39 MiB`（`118,901,850` 字节） | `59e6acfad1a2027ce7738a2b85433b5fbdec18c40ec21b47a25660c66565c2f6` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261221_2131-squashfs-sysupgrade.bin` | `113.10 MiB`（`118,589,712` 字节） | `fb1dd00f6313b7e620cab459906afb1a1fe7fa2f561f068e50df227d8eda9199` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261221_2131-squashfs-factory.bin` | `55.79 MiB`（`58,499,212` 字节） | `323dec91e201784eb818d274d3c159423ba5f8bda8eac7fdd64bfb2756853b00` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261221_2131-squashfs-sysupgrade.bin` | `55.46 MiB`（`58,153,232` 字节） | `5b666aff54c94d4b67e13f577d4b6fbebc76ccce5fdbc73c13f51bd316704deb` |

### 为什么值得更新 & 上游核心改动与驱动亮点
- **Qualcomm AX EDMA 内存序修复（`8883e10`）**：`qca_edma.c` 使用 release / acquire 内存序发布 EDMA 回调，消除多核并发场景下的回调可见性竞态。
- **AX PPE 转发、VLAN 与 QoS 多项修复（`c6855e0`、`472b5bd`、`666c304`、`cf4030e`、`b8c15b5`）**：
  - 修复 AX PPE CPU 上送路径中 VLAN 标签丢失问题（`qca_ppe_vlan.c`）；
  - 有效 MTU 变化时自动失效已整形的 PPE 流表（`qca_ppe_flow_offload.c`），防止 MTU 变更后分片/转发异常；
  - 替换 qdisc 时清理陈旧的 PPE RED / GRED 句柄（`qca_ppe_scheduler.c`）；
  - `qca-ppe-qos` 升级至 `20261220-r1`，支持解析命名与堆叠式 WAN VLAN 接口，并新增 QCA8K 交换芯片服务/客户双层 VLAN PPE 硬件卸载与桥接读保护（`b7048b1`、`22edbcb`）。
- **`ath11k` 无线驱动 4 项稳定性补丁（`f2b00ee`、`0a5b082`、`e5cb0c5`、`d6ce793`）**：`kmod-ath11k` 升级至 `6.18.67.7.2-r83`，在 CE 清理前停止 RX 重试、在固件恢复获取射频锁前取消扫描超时工作队列（避免死锁）、在 RCU 宽限期前取消发布对端 STA（消除并发释放竞态）并限制 WMI 扫描信道列表长度至固件缓冲区上限。
- **Flowtable 路由桥接 PVID 匹配与 pstore 轮转（`3e003ba`、`64f40ab`）**：修复 nftables / `xt_FLOWOFFLOAD` 路由流表对未标记桥接 PVID 的 VLAN 键匹配；轮转 AX `pstore` 崩溃归档时不再丢弃历史崩溃现场。
- **主题同步更新**：`luci-theme-carbon` 自动拉取最新 `1.2.5-r1`（`26b4de7`）。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.67~680deaa389588cfe5a00a6a2c9caf3e5-r1`（有 Docker 版）/ `6.18.67~280d81ece4542ce49615023651f9a6b0-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.67-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.67.7.2-r83`
- **默认主题与统计**：`luci-theme-carbon` `1.2.5-r1`（`26b4de7`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta7-r1` + `luci-app-honk` `26.329.50963~2feceac` + `luci-lib-daeuniverse` `26.329.50963~2feceac`
- **Tailscale & 存储**：`tailscale` `1.106.4-r1` + `luci-app-tailscale-community` `26.349.10252~5ee584a` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `1.0-r20260610`
- **系统与网络组件**：`qca-ppe-qos` `20261220-r1` + `firewall4` `2026.11.08~3722eadc-r7` + `odhcpd-ipv6only` `2026.12.18~751c0aeb-r1` + `automount` `20261220-r1` + `autocore` `20261220-r3` + `cpufreq` `20261220-r1`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.349.10252~5ee584a`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-20 — `ax6600-20261220_2131-r0-4eb6bce`

- **Release Tag**：`ax6600-20261220_2131-r0-4eb6bce`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `4eb6bce`（对比 `beb809b` 新增 `5` 个提交）
- **CI 构建**：Workflow Run `#50631651323`（`prepare` `3s` + `build (docker)` `26m33s` / `build (nodocker)` `29m18s` 并行 + `release` `27s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261220_2131-squashfs-factory.bin` | `113.39 MiB`（`118,896,474` 字节） | `af954ce01186a5a66260566868c0798801d205f220ff856e357b5fc842672325` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261220_2131-squashfs-sysupgrade.bin` | `113.10 MiB`（`118,589,712` 字节） | `219219f869e9d6198eede3db7bd011b2a08604592fbb3eefb0e32d2f668257c6` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261220_2131-squashfs-factory.bin` | `55.78 MiB`（`58,492,028` 字节） | `834db4fba70973ed710b98f2fb160efc9bafd0352a521f40f246f9fe466ba7bb` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261220_2131-squashfs-sysupgrade.bin` | `55.46 MiB`（`58,153,232` 字节） | `edf3bca49d5cb659d7c8bd47a4e65c361b8daa49a30efe82c5efdc3586851c8d` |

### 为什么值得更新 & 上游核心改动与驱动亮点
- **存储自动挂载交由 `block-mount` 并保留 `fstab`（`ff1f5e9`）**：`automount` 更新至 `20261220-r1`，移除冲突的 `15-automount` 热插拔脚本与 `system.imm_init` 依赖，仅在初次无 `/etc/config/fstab` 时生成匿名挂载策略，配合 `partexp` 与 Samba4 外接/eMMC 共享时不再覆盖用户现有 `fstab`。
- **高通平台 CPU / SoC / Wi-Fi 温度读取修正（`f66a6f1`）**：`autocore` 更新至 `20261220-r3`，按 `sysfs` `thermal_zone` 类型与优先级识别 `CPU` / `SoC` / `WiFi` 传感器（避免高通 `thermal_zone0` 被 NSS 占用导致温度读取异常），并遍历 `cpufreq/policy*` 读取实时频率。
- **CPU 调频策略校验与配置保留（`4eb6bce`）**：`cpufreq` 更新至 `20261220-r1`，按各策略实际支持的调频器与硬件频率范围初始化并校验上下限，同时将 `/etc/config/cpufreq` 纳入 `conffiles` 以便保留配置升级。
- **上游无用包清理（`49de57e`、`7d20ced`）**：移除未使用的 `default-settings`（本固件首个启动脚本已自带独立初始化保护）；同步 RTL9303 驱动修复。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.67~ebabf6a377f8b015e3ffbcb588591c28-r1`（有 Docker 版）/ `6.18.67~c288e3a00a984af4c59b1c249c73af96-r1`（无 Docker 版）+ **Detached BTF**：`vmlinux-btf` `6.18.67-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.67.7.2-r81`
- **默认主题与统计**：`luci-theme-carbon` `1.2.4-r1`（`dd8498e`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta7-r1` + `luci-app-honk` `26.329.50963~2feceac` + `luci-lib-daeuniverse` `26.329.50963~2feceac`
- **Tailscale & 存储**：`tailscale` `1.106.4-r1` + `luci-app-tailscale-community` `26.349.10252~5ee584a` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `1.0-r20260610`
- **系统与网络组件**：`automount` `20261220-r1` + `autocore` `20261220-r3` + `cpufreq` `20261220-r1` + `firewall4` `2026.11.08~3722eadc-r7` + `odhcpd-ipv6only` `2026.12.18~751c0aeb-r1` + `qca-ppe-qos` `20261218-r1`
- **仅有 Docker 版（`docker`）额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.349.10252~5ee584a`（共 `410` 个包；**无 Docker 版**共 `373` 个包）

---

## 2026-12-20 — `ax6600-20261220_0401-r0-beb809b`（首个「有 Docker 版 / 无 Docker 版」双版本并行发布）

- **Release Tag**：`ax6600-20261220_0401-r0-beb809b`
- **上游基准**：`VIKINGYFY/immortalwrt` `owrt` @ `beb809b`（同 `r0-beb809b`，新增首次双版本并行构建架构 + 出厂解除 SSH 网卡硬绑定）
- **CI 构建**：Workflow Run `#50533139003`（`prepare` `5s` + `build (docker)` `31m16s` / `build (nodocker)` `33m29s` 并行 + `release` `27s`）

### 双版本固件清单
| 版本 | 类型 | 文件名 | 大小 | SHA256 |
| :---: | :---: | :--- | :---: | :--- |
| **有 Docker 版**（`docker`） | Factory | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261220_0401-squashfs-factory.bin` | `113.39 MiB` | `e6e041920f8537de178487e34dd6664990df0e518c002b00ccb254ed16ec22ee` |
| **有 Docker 版**（`docker`） | Sysupgrade | `immortalwrt-ax6600-docker-jdcloud_re-cs-02-20261220_0401-squashfs-sysupgrade.bin` | `113.10 MiB` | `75c00c63cf189dcf37fd638a26f3c38f27fbdca156f5deaaa4c26f467cb81743` |
| **无 Docker 版**（`nodocker`） | Factory | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261220_0401-squashfs-factory.bin` | `55.78 MiB` | `99a6b351d2f7741158b3c798f79bdd139dc107445a4b68824beb1245c7eda62c` |
| **无 Docker 版**（`nodocker`） | Sysupgrade | `immortalwrt-ax6600-nodocker-jdcloud_re-cs-02-20261220_0401-squashfs-sysupgrade.bin` | `55.46 MiB` | `95bd4804c68380f8c227b2413eb6fc2394d80c9988ba4c0eac9d5e653252084c` |

### 本次亮点
- **新增无 Docker 版（`nodocker`，立减约 `57.6 MiB`）**：完整保留 Samba4 局域网共享、`partexp` 分区扩容、Honk（外置 `vmlinux-btf`）、Tailscale、Carbon 主题、三频免 DFS 默认信道、2.5G/LAN1 网口互换与物理按键定制，仅精简移除 `dockerd` / `docker` / `docker-compose` / `containerd` / `runc` / `tini` / `luci-app-dockerman`（`410` → `373` 个包，体积从 `113.10 MiB` 降至 `55.46 MiB`）。
- **出厂解除 SSH 网卡硬绑定**：首次刷机自动清理 `dropbear` 默认 `DirectInterface='lan'`，配完 Tailscale 即可直接 SSH 访问（保留配置升级不覆盖现有设置）。
- **CI 升级**：全链路 GitHub Actions 升级至原生 Node 24，并固定后续所有自动构建统一产出 **有 Docker 版**（`-docker-`）与 **无 Docker 版**（`-nodocker-`）。

### 内置核心组件版本（两版共享）
- **Kernel**：`6.18.67~ebabf6a377f8b015e3ffbcb588591c28-r1` + **Detached BTF**：`vmlinux-btf` `6.18.67-r1`
- **无线驱动**：`kmod-ath11k` / `kmod-ath11k-ahb` / `kmod-ath11k-pci` `6.18.67.7.2-r81`
- **默认主题与统计**：`luci-theme-carbon` `1.2.4-r1`（`dd8498e`）+ `nlbwmon` `2025.06.02~29236be6-r2`
- **Honk 全家桶**：`honk` `0.1.0_beta7-r1` + `luci-app-honk` `26.329.50963~2feceac` + `luci-lib-daeuniverse` `26.329.50963~2feceac`
- **Tailscale & 存储**：`tailscale` `1.106.4-r1` + `samba4-server` `4.24.5-r3` + `wsdd2` `2023.12.21~b676d8ac-r2` + `luci-app-partexp` `2.0.5-r20260318`（`ef79d6b`）+ `luci-app-athena-led` `1.0-r20260610`
- **网络与防火墙**：`firewall4` `2026.11.08~3722eadc-r7` + `odhcpd-ipv6only` `2026.12.18~751c0aeb-r1` + `qca-ppe-qos` `20261218-r1`
- **仅有 Docker 版额外包含**：`dockerd` `29.6.1-r1` + `docker` `29.6.1-r1` + `docker-compose` `5.8.1-r1` + `tini` `0.19.0-r4` + `luci-app-dockerman` `26.349.10252~5ee584a`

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
