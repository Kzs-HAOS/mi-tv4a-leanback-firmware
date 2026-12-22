#!/system/bin/sh
while true; do
pm enable com.yuu.settings/.MainActivity
settings put global wifi_watchdog_on 0
ifconfig wlan0 192.168.1.49 netmask 255.255.255.0 up
route add default gw 192.168.1.1 dev wlan0
setprop service.adb.tcp.port 5555
sleep 4
done
