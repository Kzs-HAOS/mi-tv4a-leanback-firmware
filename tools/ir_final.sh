#!/system/bin/sh
sleep 5
/system/xbin/su --auto-daemon &
mount -o remount,rw /
rm -f /sbin/su
ln -s /system/xbin/su /sbin/su
mount -o remount,ro /
# keep WiFi stable (disable framework deauth on weak RSSI)
settings put global wifi_watchdog_on 0
# network self-healing daemon
setsid /system/bin/netwatch.sh >/dev/null 2>&1 &
