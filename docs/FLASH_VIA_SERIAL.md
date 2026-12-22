# 串口刷入与全盘备份指南

> **仅串口刷入。仅尝试串口刷入，为试验 ADB。**
> 本项目不提供 U 盘卡刷包；所有写操作均通过 U-Boot 串口完成。

## 0. 设备与分区

| 项目 | 值 |
|---|---|
| 设备 | 小米电视 4A 32" (`matrix`) |
| SoC | Amlogic S905X / TXL |
| Android | 6.0.1 |
| 串口 | COM15，115200-8-N-1 |
| U-Boot 提示符 | `txl_matrix#` |
| eMMC boot LBA | `0x11F000` |
| eMMC system LBA | `0x12D000` |
| 块大小 | 512 字节 |

Release 镜像块数：

| 镜像 | 大小 | 块数 |
|---|---|---|
| `boot.img.supersu` | 9,187,328 B | `0x4618` (17,944) |
| `system.img`（`system.img.gz` 解压后） | 1,073,741,824 B | `0x200000` (2,097,152) |

## 1. 进入 U-Boot

上电瞬间以高频回车（约 100–300 ms 一次）抢在 `bootdelay` 结束前进入 `txl_matrix#`。Linux 侧可用 `tools/grab_uboot.ps1` 自动抢提示符。

## 2. 全盘备份（必须先行）

在改动任何分区之前，先把 eMMC 内容读出保存：

```sh
txl_matrix# mmc read 0x1080000 0x11F000 0x4618
txl_matrix# md 0x1080000 0x10          # 应看到 "ANDROID!" 头
```

通过串口将读出的数据回传保存（或使用 `tools/ymodem_send.py` 的反向流程 / `tools/read_via_volume.ps1` 按 LBA 回读 U 盘镜像）。system 分区 1.0 GB 需分块回读并校验 md5，确认备份完整后再继续。

## 3. 准备写有镜像的 U 盘

Windows 下用卷句柄按 LBA 直接写入（不要用资源管理器复制文件）：

```powershell
# 假设 U 盘盘符为 F:
# boot.img.supersu -> U 盘 LBA 0x11F000
# system.img       -> U 盘 LBA 0x12D000
```

仓库 `tools/write_system_usb.ps1` 与 `tools/flash_boot_now.ps1` 提供了按 LBA 分块写入与 ext4 魔数 `0x53EF` 回读校验的实现，请按实际盘符修改后使用。

> 注意：`system.img.gz` 需先解压为 1.0 GB 原始 `system.img` 再写入。

## 4. 串口刷入 boot

```sh
txl_matrix# usb start
txl_matrix# usb dev 1
txl_matrix# usb read 0x1080000 0x11F000 0x4618
txl_matrix# md 0x1080000 0x10          # 校验 ANDROID! 头
txl_matrix# mmc write 0x1080000 0x11F000 0x4618
txl_matrix# mmc read 0x1080000 0x11F000 0x8
txl_matrix# md 0x1080000 0x10          # 回读校验
```

也可不经过 U 盘，用 `loady` 经 YMODEM 直接把 `boot.img.supersu` 传入内存 `0x1080000`，再执行 `mmc write 0x1080000 0x11F000 0x4618`（发送端 `tools/ymodem_send.py`）。

## 5. 串口刷入 system

```sh
txl_matrix# usb read 0x1080000 0x12D000 0x200000
txl_matrix# mmc write 0x1080000 0x12D000 0x200000
```

> system 为 1.0 GB，单次传输耗时较长；若 `usb read` 单次不支持 0x200000 块，请拆分为多次 `usb read` + `mmc write`，按 LBA 与块数顺序累加。

## 6. 启动与验证

```sh
txl_matrix# run storeboot
```

首次开机约 1–2 分钟。开机钩子 `/system/etc/install-recovery-2.sh` 会自动：

1. 修复 `/sbin/su` 权限与文件
2. 覆盖 WiFi 配置为默认 SSID 并关闭 WiFi watchdog
3. 启动 `/system/bin/netwatch.sh` 常驻守护
4. `/system/bin/perfmax.sh` 应用一次性能配置

验证命令（ADB 连通后）：

```sh
adb connect 10.0.0.1:5555
adb -s 10.0.0.1:5555 shell "getprop sys.boot_completed"
adb -s 10.0.0.1:5555 shell "su -c id"
adb -s 10.0.0.1:5555 shell "sh /system/bin/fullcheck.sh"
```

## 7. 回退

若刷入异常，将步骤 2 备份的原始 boot / system 按相同 LBA 写回即可恢复原厂系统。

## 8. 安全提示

- 刷机前确保电量充足，过程中不得断电
- 本固件仅用于串口刷入试验与 ADB 调试，不承担日常使用稳定性
- 成品 `system.img` 内含制作者调试用自定义 WiFi 配置，公开分发前请替换 `/system/etc/wpa_kzs.conf` 与 `/system/etc/wcs_kzs.xml` 中的密码（模板见 `scripts/*.example`）
