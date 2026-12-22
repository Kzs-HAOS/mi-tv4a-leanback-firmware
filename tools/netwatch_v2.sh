#!/system/bin/sh
# netwatch v2 - ADB/WiFi self-heal, runs as init context (root), permissive SELinux
L=/data/local/tmp/netwatch.log
C=0
while true; do
  settings put global wifi_watchdog_on 0
  setprop service.adb.tcp.port 5555
  ifconfig wlan0 192.168.1.49 netmask 255.255.255.0 up
  route | grep -q '^default'
  if [ $? -ne 0 ]; then
    route add default gw 192.168.1.1 dev wlan0
  fi
  grep -qi 15B3 /proc/net/tcp
  if [ $? -ne 0 ]; then
    echo "adbd-down $(date +%H:%M:%S)" >> $L
    killall adbd
    setprop ctl.start adbd
  fi
  C=$((C+1))
  if [ $C -ge 24 ]; then
    C=0
    grep -i 15B3 /proc/net/tcp | grep -qi ' 01 '
    if [ $? -ne 0 ]; then
      echo "idle-recycle $(date +%H:%M:%S)" >> $L
      killall adbd
      setprop ctl.start adbd
    fi
  fi
  sleep 5
done
