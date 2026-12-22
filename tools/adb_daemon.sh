#!/system/bin/sh
# ADB network self-healing daemon for matrix (Android 6.0 / Leanback)
# Ensures wlan0 has static IP + default route + adbd listening on 5555.
# Independent of framework DHCP (eth0 wrongly owns dhcpcd on this ROM).
IP=192.168.1.49
GW=192.168.1.1
NET=255.255.255.0
LOG=/data/local/tmp/adb_daemon.log

log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }

log "=== adb_daemon started ==="
# disable eth0 dhcpcd so wlan0 is the only network
setprop net.dhcpc.eth0.enable 0 2>/dev/null
stop dhcpcd_eth0 2>/dev/null

fail=0
while true; do
    # 1) ensure wlan0 IP
    CUR=$(ifconfig wlan0 2>/dev/null | grep -o 'inet addr:[0-9.]*' | head -1 | cut -d: -f2)
    if [ "$CUR" != "$IP" ]; then
        ifconfig wlan0 "$IP" netmask "$NET" up 2>/dev/null
        log "ip set -> $IP (was '$CUR')"
    fi

    # 2) ensure default route via wlan0
    HASDEF=$(awk '$2=="00000000" && $1 ~ /wlan0/ {print $1}' /proc/net/route 2>/dev/null)
    if [ -z "$HASDEF" ]; then
        route add default gw "$GW" dev wlan0 2>/dev/null
        log "default route added"
    fi

    # 3) ensure adbd listening on 5555 (hex 15B3)
    if ! grep -qi ':15B3' /proc/net/tcp 2>/dev/null; then
        setprop service.adb.tcp.port 5555
        stop adbd 2>/dev/null
        start adbd 2>/dev/null
        log "adbd restarted"
    fi

    # 4) detect link down (ping gateway); force wifi reconnect after 6 consecutive fails
    if ping -c 1 -W 1 "$GW" >/dev/null 2>&1; then
        fail=0
    else
        fail=$((fail+1))
        if [ "$fail" -ge 6 ]; then
            log "link down, forcing wifi reconnect"
            svc wifi disable
            sleep 2
            svc wifi enable
            fail=0
        fi
    fi
    sleep 5
done
