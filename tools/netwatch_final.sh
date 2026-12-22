#!/system/bin/sh
IP=192.168.1.49
GW=192.168.1.1
L=/data/local/tmp/netwatch.log
echo "$(date +%H:%M:%S) daemon start" >> $L
while true; do
# keep wifi watchdog off (prevents framework deauth on weak RSSI)
settings put global wifi_watchdog_on 0 >/dev/null 2>&1
# ensure IP
ifconfig wlan0 $IP netmask 255.255.255.0 up >/dev/null 2>&1
# ensure default route
if ! grep -q wlan0 /proc/net/route 2>/dev/null || ! grep -i 00000000 /proc/net/route | grep -q wlan0; then
route add default gw $GW dev wlan0 >/dev/null 2>&1
echo "$(date +%H:%M:%S) route" >> $L
fi
# ensure adbd listening
if ! grep -qi 15B3 /proc/net/tcp 2>/dev/null; then
setprop service.adb.tcp.port 5555
stop adbd
start adbd
echo "$(date +%H:%M:%S) adbd" >> $L
fi
sleep 4
done
