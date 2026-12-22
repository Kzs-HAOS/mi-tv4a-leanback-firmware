#!/system/bin/sh
IP=192.168.1.49
GW=192.168.1.1
L=/data/local/tmp/netwatch.log
while true; do
CUR=$(ifconfig wlan0 2>/dev/null | grep -o 'inet addr:[0-9.]*' | head -1 | cut -d: -f2)
if [ "$CUR" != "$IP" ]; then
ifconfig wlan0 $IP netmask 255.255.255.0 up
echo "$(date +%H:%M:%S) ip $CUR->$IP" >> $L
fi
if ! grep -q 00000000 /proc/net/route 2>/dev/null || ! grep '00000000' /proc/net/route | grep -q wlan0; then
route add default gw $GW dev wlan0 2>/dev/null
echo "$(date +%H:%M:%S) route" >> $L
fi
if ! grep -qi 15B3 /proc/net/tcp 2>/dev/null; then
setprop service.adb.tcp.port 5555
stop adbd
start adbd
echo "$(date +%H:%M:%S) adbd" >> $L
fi
sleep 5
done
