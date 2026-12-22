#!/system/bin/sh
cp /system/etc/wpa_kzs.conf /data/misc/wifi/wpa_supplicant.conf
cp /system/etc/wcs_kzs.xml /data/misc/wifi/WifiConfigStore.xml
chown wifi:wifi /data/misc/wifi/wpa_supplicant.conf /data/misc/wifi/WifiConfigStore.xml
chmod 660 /data/misc/wifi/wpa_supplicant.conf /data/misc/wifi/WifiConfigStore.xml
settings put global wifi_watchdog_on 0
/system/xbin/su --auto-daemon &
mount -o remount,rw /
rm -f /sbin/su
ln -s /system/xbin/su /sbin/su
mount -o remount,ro /
exec /system/bin/netwatch.sh
