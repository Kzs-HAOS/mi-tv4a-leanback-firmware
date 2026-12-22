#!/system/bin/sh
sleep 5
/system/xbin/su --auto-daemon &
mount -o remount,rw /
rm -f /sbin/su
ln -s /system/xbin/su /sbin/su
mount -o remount,ro /
# network self-healing daemon for stable ADB (wifi + ethernet)
nohup /system/bin/netwatch.sh >/dev/null 2>&1 &
