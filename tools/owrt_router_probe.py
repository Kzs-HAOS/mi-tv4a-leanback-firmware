#!/usr/bin/env python3
"""Probe kzs1 router admin (192.168.1.1) from OpenWrt via SSH tunnel/exec."""
import paramiko

c=paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect('10.0.0.1',username='root',password='<GATEWAY_PASSWORD>',timeout=10,allow_agent=False,look_for_keys=False)

def run(cmd):
    stdin,stdout,stderr=c.exec_command(cmd,timeout=20)
    return stdout.read().decode('utf-8','replace')+stderr.read().decode('utf-8','replace')

for cmd in [
 'echo === HTTP HEAD 192.168.1.1 ===',
 'wget -qO- --timeout=3 http://192.168.1.1/ 2>&1 | head -20',
 'echo === HTTP 192.168.1.1 with common paths ===',
 'wget -qO- --timeout=3 http://192.168.1.1/cgi-bin/luci 2>&1 | head -10',
 'echo === telnet 192.168.1.1 port check ===',
 'nc -z -w 2 192.168.1.1 22 && echo SSH_OPEN || echo SSH_CLOSED',
 'nc -z -w 2 192.168.1.1 23 && echo TELNET_OPEN || echo TELNET_CLOSED',
 'nc -z -w 2 192.168.1.1 80 && echo HTTP_OPEN || echo HTTP_CLOSED',
 'echo === scan wifi bssids via openwrt if available ===',
 'iw dev 2>/dev/null | head -10',
]:
    print('$',cmd)
    print(run(cmd)[:1800])
    print()
c.close()
