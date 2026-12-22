#!/usr/bin/env python3
"""SSH into OpenWrt 10.0.0.1 and probe the network path to the TV and kzs1 router."""
import paramiko, time

c=paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect('10.0.0.1',username='root',password='<GATEWAY_PASSWORD>',timeout=10,allow_agent=False,look_for_keys=False)

def run(cmd):
    stdin,stdout,stderr=c.exec_command(cmd,timeout=15)
    out=stdout.read().decode('utf-8','replace')
    err=stderr.read().decode('utf-8','replace')
    return out+err

for cmd in [
 'echo === OWRT INFO ===',
 'cat /etc/openwrt_release | head -4',
 'ifconfig | grep -E "inet addr|inet " | head -10',
 'echo === ROUTE ===',
 'route -n | head -10',
 'echo === PING TV 192.168.1.49 ===',
 'ping -c 2 -W 2 192.168.1.49',
 'echo === ARP ===',
 'cat /proc/net/arp | head -10',
 'echo === DNAT RULE ===',
 'nft list ruleset 2>/dev/null | grep -A3 -B2 5555 || iptables -t nat -L -n 2>/dev/null | grep 5555',
 'echo === PING kzs1 192.168.1.1 ===',
 'ping -c 2 -W 2 192.168.1.1',
]:
    print('$',cmd)
    print(run(cmd)[:1500])
    print()
c.close()
