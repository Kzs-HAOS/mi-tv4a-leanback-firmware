# 小米电视 4A 原生安卓 TV 精简固件

> **小米电视 4A（matrix / Amlogic S905X·TXL / Android 6.0.1）原生 Android TV / Leanback 精简固件**
>
> **仅串口刷入。仅尝试串口刷入，为试验 ADB。**
>
> 本项目为实验性固件，不承诺日常稳定使用；刷机前请务必通过串口完成 eMMC 全盘备份，风险自负。

---

## 一、项目定位

将小米电视 4A 32 英寸（代号 `matrix`，Android 6.0.1，Amlogic S905X/TXL）改造为接近原生 Android TV / Leanback 的体验，同时保留完整的底层调试能力：

- 串口 U-Boot 与 root shell
- 无线 / 有线 ADB（免授权弹窗）
- SuperSU 2.82 内置 root
- scrcpy 投屏
- 接近原生的 Leanback 桌面与设置

**刷入方式限定为串口（U-Boot）**。本项目的主要目的是验证串口刷入与 ADB 调试链路，不提供 U 盘卡刷包，也不建议作为主力电视系统长期使用。

## 二、已实现功能

### 1. 底层与刷机

| 功能 | 实现说明 |
|---|---|
| U-Boot 串口进入 | `txl_matrix#` 提示符，115200 波特率，抢 `bootdelay` 进入 |
| eMMC 全盘备份 | 通过 U-Boot `usb read` / `mmc read` 与 Windows 卷句柄按 LBA 回读，先备份再改动 |
| 分区刷写 | boot LBA `0x11F000`、system LBA `0x12D000`，支持 `mmc write` 与 `loady` YMODEM |
| boot.img 重打包 | 修正 `ANDROID!` 头 kernel/ramdisk 偏移、页大小、cmdline；在 WSL ext4 环境打包以避免 drvfs 777 触发 init insecure |
| 串口 root shell | COM15 / 115200，支持交互式 root shell 与 base64 分块 + md5 校验写文件 |

### 2. 系统与桌面

| 功能 | 实现说明 |
|---|---|
| AOSP Leanback 桌面 | 采用 `LeanbackOnFire v1.63`（`com.amazon.tv.leanbacklauncher`），接近原生 Android TV 界面 |
| 精简小米生态 | 禁用 33 个小/生态与推广包（完整清单见 `scripts/disable_xiaomi.sh`），搜狗输入法及其离线语音服务彻底禁用 |
| 原生设置 | 采用 `yuu.ink Settings`（`com.yuu.settings`），替代无法在 ARM 上运行的 x86 odex 版 AOSP Settings；桌面已添加启动快捷方式 |
| HDMI 输出 | 在 system 中强制配置 HDMI 输出，避免无屏幕/串口调试时输出关闭 |
| 开源中文输入法 | 同文 Trime（`com.osfans.trime`）替代搜狗 |

### 3. Root 与 ADB

| 功能 | 实现说明 |
|---|---|
| SuperSU 2.82 内置 | ARMv7 PIE `daemonsu`、静态 `su`、配置默认授权 `grant`、关闭通知与重新认证，不弹「SU 文件被占用」 |
| `/sbin/su` 修复 | 开机钩子 remount rootfs rw 后以 `/system/xbin/su` 覆盖坏 `/sbin/su` 并恢复 `6755` 权限 |
| 强制 ADB | `ro.adb.secure=0`、`ro.debuggable=1`、`service.adb.tcp.port=5555`、预置 `adb_keys`，**无授权确认弹窗** |
| 无线 + 有线双模式 | USB ADB 双模式 + TCP 5555 无线 ADB；默认 WiFi，网线仅作临时调试 |
| 守护保活 | `netwatch.sh` 保持 5555 监听、Settings 组件可用、WiFi watchdog 关闭；**绝不 kill adbd**，避免挂死 |
| scrcpy 投屏 | 经网关 DNAT 通道使用 `scrcpy -s 10.0.0.1:5555` 投屏 |

### 4. 网络与自愈

| 功能 | 实现说明 |
|---|---|
| WiFi 自动连接 | 开机钩子在 framework 加载前覆盖 `wpa_supplicant.conf` 与 `WifiConfigStore.xml`，防止框架回退到旧配置；DHCP 自动获取 IP，关闭 `wifi_watchdog_on` |
| 位置权限 | 已向 Leanback 桌面授予 `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`，满足 Android 6 读取 WiFi SSID 的权限要求，使网络状态指示器正常显示 |
| 网关 DNAT | OpenWrt 侧 `10.0.0.1:5555 → <TV_IP>:5555`（masquerade），绕开 PC 到电视的 ARP 解析异常 |
| 临时有线调试 | 需要时 `ifconfig eth0 up` 接网线，调试完毕 `ifconfig eth0 down` 回到 WiFi |
| 性能锁定 | `perfmax.sh` 开机一次性应用：CPU 四核 `performance` + 最高频 1.512 GHz + `hmp_boost=1`，GPU 自动顶频 666 MHz，I/O `deadline` + 队列 512 + 预读 512 KB；**不锁 `min_freq`**，把频率控制权交还温控，避免锁频与温控拉锯卡顿 |

### 5. 预装 Root 玩机工具

全部为兼容 Android 6.0（API 23）的 armeabi-v7a 版本，APK 与来源见 `roottools/`：

| 工具 | 版本 | 用途 |
|---|---|---|
| Kernel Adiutor | 0.9.10.1 | CPU/GPU 调频与内核参数 |
| Amaze File Manager | 3.5.3 | 文件管理 |
| AdAway | 4.3.6 | hosts 去广告 |
| AppOpsX | 1.2.5 | AppOps 权限管理 |
| TermOne Plus | 5.7.1 | 终端模拟器 |
| MT 管理器 | 2.18.0 | 双窗口文件管理 / APK 逆向（最新版在 Android 6 会崩溃，故采用 TargetSdk 28 兼容版） |

## 三、串口刷入方法（唯一支持方式）

> 详细步骤见 [`docs/FLASH_VIA_SERIAL.md`](docs/FLASH_VIA_SERIAL.md)。

概要：

1. 串口 COM15，115200-8-N-1，高频回车抢入 U-Boot `txl_matrix#`。
2. **先全盘备份 eMMC**（`mmc read` 读出 boot / system 等分区并保存），确认备份完整。
3. 刷入 boot：
   ```sh
   usb start
   usb read ${loadaddr} 0x... <boot_blocks>
   mmc write ${loadaddr} 0x11F000 <boot_blocks>
   ```
   或 `loady` 经 YMODEM 传 `boot.img.supersu` 后写入。
4. 刷入 system：
   ```sh
   mmc write ${loadaddr} 0x12D000 <system_blocks>
   ```
   `system.img.gz` 需先解压为 1.0 GB 原始 ext4 镜像 `system.img` 再写入。
5. `run storeboot` 启动，首次开机约 1–2 分钟。

## 四、连接与验证

- **串口**：COM15 / 115200，`tools/sr3.py` 可直接进入 root shell
- **ADB（无线，经网关 DNAT）**：`adb connect 10.0.0.1:5555`
- **投屏**：`scrcpy -s 10.0.0.1:5555 --max-size 960 --max-fps 24 --bit-rate 1500K`
- **root 校验**：`adb -s 10.0.0.1:5555 shell "su -c id"` → `uid=0(root)`
- **功能自检脚本**：`scripts/fullcheck.sh`、`scripts/check_nw.sh`、`scripts/verify_apps.sh`

## 五、仓库结构

```text
.
├── README.md                     本文件
├── LICENSE                       脚本许可（固件第三方组件版权归原作者）
├── docs/
│   └── FLASH_VIA_SERIAL.md       串口刷入与备份完整步骤
├── scripts/                      开机钩子、守护、性能、权限、禁用清单、校验脚本
│   ├── install-recovery-2.sh     开机钩子（修 su + 覆盖 WiFi 配置 + exec netwatch）
│   ├── netwatch.sh               ADB 保活守护（v6，性能仅开机应用一次）
│   ├── perfmax.sh                性能配置（v2，不与温控拉锯）
│   ├── disable_xiaomi.sh         33 个小米生态包禁用清单
│   ├── suprefs.xml               SuperSU 默认 grant 配置
│   ├── wpa_kzs.conf.example      WiFi 配置模板（密码需自行填写）
│   ├── wcs_kzs.xml.example       WifiConfigStore 模板（密码需自行填写）
│   └── fullcheck.sh / check_nw.sh / verify_apps.sh
├── tools/                        串口、刷机、镜像打包、ADB 工具集
└── roottools/                    玩机工具 APK 来源清单（APK 本体见 Release）
```

**Release 资产**（体积较大的二进制文件）：

| 文件 | 说明 |
|---|---|
| `system.img.gz` | 最终精简 system 镜像（1.0 GB ext4 的 gzip 压缩） |
| `boot.img.supersu` | 最终 boot 镜像（含 SuperSU 2.82 root ramdisk） |
| `ramdisk.final.gz` | 最终 ramdisk |
| `roottools-apks.zip` | 6 款 Root 玩机工具 APK + 来源 URL |
| `LeanbackOnFire_v1.63-release.apk` | Leanback 桌面 APK |

## 六、已知限制与风险

1. **实验性质**：仅用于串口刷入试验与 ADB 调试，不保证所有硬件功能（如红外、蓝牙语音、投屏协议）完整。
2. **温控保护**：长期锁频高负载下温度可达 80°C 以上，温控会自动降频；本固件已避免锁死 `min_freq` 以防频率震荡卡顿，但被动散热下无法持续维持 1.512 GHz。
3. **WiFi 链路**：2.4 GHz 协商速率约 18 Mbps，投屏建议降低分辨率/码率；PC 与电视直连存在 ARP 解析异常，推荐经网关 DNAT 连接。
4. **凭据提示**：成品 `system.img` 内含制作者调试时使用的自定义 WiFi 配置；若用于公开分发，请自行重打包或替换 `/system/etc/wpa_kzs.conf` 与 `/system/etc/wcs_kzs.xml` 中的密码。仓库内文本文件均已脱敏，仅保留占位符。
5. **第三方版权**：SuperSU、LeanbackOnFire、yuu.ink Settings 及各玩机工具版权归各自作者所有，本仓库仅提供配置与集成脚本。

## 七、执行名单

- Kzs-HAOS（固件制作、串口刷入、ADB 调试与验证）
- 姚子谦

## 八、致谢

感谢 AOSP / LineageOS、Chainfire SuperSU、LeanbackOnFire、yuu.ink 及各开源工具作者。
