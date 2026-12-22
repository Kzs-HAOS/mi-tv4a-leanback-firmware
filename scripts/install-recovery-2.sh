#!/system/bin/sh
# 开机钩子：由 SuperSU 原版 install-recovery.sh 末尾调用，不被 daemonsu 覆盖

# 1) 修复 /sbin/su：rootfs(/sbin) 开机是只读，remount rw 后直接替换为好的 SuperSU su
#    坏的 /sbin/su 会导致敲 su 报 setgid failed + SuperSU app 报"SU文件被占用"
mount -o remount,rw / 2>/dev/null
cp /system/xbin/su /sbin/su 2>/dev/null
chown root:root /sbin/su 2>/dev/null
chmod 6755 /sbin/su 2>/dev/null
mount -o remount,ro / 2>/dev/null

# 2) framework 加载前覆盖为 kzs WiFi 配置（防止回退到 kzs1）
cp /system/etc/wpa_kzs.conf /data/misc/wifi/wpa_supplicant.conf
cp /system/etc/wcs_kzs.xml /data/misc/wifi/WifiConfigStore.xml
chown wifi:wifi /data/misc/wifi/wpa_supplicant.conf /data/misc/wifi/WifiConfigStore.xml
chmod 660 /data/misc/wifi/wpa_supplicant.conf /data/misc/wifi/WifiConfigStore.xml
settings put global wifi_watchdog_on 0

# 3) 常驻守护（exec 替代本进程，避免被 oneshot cgroup 杀掉）
exec /system/bin/netwatch.sh
