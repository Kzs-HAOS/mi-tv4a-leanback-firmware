#!/system/bin/sh
SU=/system/xbin/su
echo "===== 1. SUPERSU ROOT ====="
echo "-- su 版本 --"
$SU -v 2>&1
echo "-- root身份 --"
$SU -c 'id' 2>&1
echo "-- daemonsu 进程 --"
ps | grep daemonsu | grep -v grep
echo "-- su 二进制 --"
ls -l /system/xbin/su /system/xbin/daemonsu 2>&1

echo "===== 2. 原生设置 ====="
echo "-- 字体/设置包是否存在 --"
pm list packages | grep -iE "com.android.settings|yuu.settings|leanback"
echo "-- 原生 Settings 能否启动 --"
am start -n com.android.settings/com.android.settings.Settings 2>&1 | head -3
echo "-- yuu Settings 快捷方式 --"
pm list packages -f | grep -iE "yuu|settings"

echo "===== 3. 小米/生态软件残留 ====="
echo "-- 所有已装包（过滤小米生态关键字）--"
pm list packages | grep -iE "miui|xiaomi|milink|mijia|mi\.|com.mi|letv|leeco|lemall|yuu|tvshop|market|store|game|ad" | head -60
echo "-- 包总数 --"
pm list packages | wc -l

echo "===== 4. 外部网站连通 ====="
echo "-- DNS 解析 --"
ping -c 1 -W 2 www.baidu.com 2>&1 | head -3
echo "-- curl 外网 --"
$SU -c 'curl -s -o /dev/null -w "baidu:%{http_code} time:%{time_total}s\n" --max-time 8 http://www.baidu.com' 2>&1
$SU -c 'curl -s -o /dev/null -w "google:%{http_code} time:%{time_total}s\n" --max-time 8 http://www.google.com' 2>&1
echo "-- 默认路由/DNS --"
getprop net.dns1
ip route 2>/dev/null | grep default

echo "===== 5. 开机钩子/守护 ====="
echo "-- install-recovery.sh（SuperSU原版） --"
cat /system/etc/install-recovery.sh 2>&1 | tail -3
echo "-- install-recovery-2.sh 存在 --"
ls -l /system/etc/install-recovery-2.sh 2>&1
echo "-- netwatch 守护进程 --"
ps | grep netwatch | grep -v grep || echo NO_NETWATCH
echo "-- 当前 WiFi/SSID --"
$SU -c 'dumpsys wifi 2>/dev/null | grep -m1 "mWifiInfo:"' 2>&1
ip addr show wlan0 2>/dev/null | grep "inet "
echo "===== DONE ====="
