#!/bin/sh
# 在 OpenWrt 上把 10.0.0.1:5555 映射到电视 <tv-ip>:5555
# 用法: sh setup_adb_dnat.sh <tv-ip>
TV_IP="$1"
if [ -z "$TV_IP" ]; then
  echo "usage: $0 <tv-ip>"
  exit 1
fi

# 清理旧规则（可重复执行）
while iptables -t nat -C PREROUTING -d 10.0.0.1 -p tcp --dport 5555 -j DNAT --to-destination "$TV_IP:5555" 2>/dev/null; do
  iptables -t nat -D PREROUTING -d 10.0.0.1 -p tcp --dport 5555 -j DNAT --to-destination "$TV_IP:5555"
done
while iptables -t nat -C POSTROUTING -d "$TV_IP" -p tcp --dport 5555 -j MASQUERADE 2>/dev/null; do
  iptables -t nat -D POSTROUTING -d "$TV_IP" -p tcp --dport 5555 -j MASQUERADE
done
while iptables -C FORWARD -d "$TV_IP" -p tcp --dport 5555 -j ACCEPT 2>/dev/null; do
  iptables -D FORWARD -d "$TV_IP" -p tcp --dport 5555 -j ACCEPT
done

iptables -t nat -A PREROUTING -d 10.0.0.1 -p tcp --dport 5555 \
  -j DNAT --to-destination "$TV_IP:5555"
iptables -t nat -A POSTROUTING -d "$TV_IP" -p tcp --dport 5555 \
  -j MASQUERADE
iptables -I FORWARD -d "$TV_IP" -p tcp --dport 5555 -j ACCEPT

echo "DNAT 10.0.0.1:5555 -> $TV_IP:5555 installed"
iptables -t nat -nvL PREROUTING | grep 5555
iptables -t nat -nvL POSTROUTING | grep 5555
