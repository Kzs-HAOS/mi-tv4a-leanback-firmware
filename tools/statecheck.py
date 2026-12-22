#!/usr/bin/env python3
"""Comprehensive TV state check over COM15 root shell. Robust prompt detection, echo verification."""
import serial, time, sys

PORT='COM15'; BAUD=115200
PROMPTS=[b'root@matrix:/ #',b'shell@matrix:/ $',b'shell@matrix:/ #',b'root@matrix:/ $']

ser=serial.Serial(PORT,BAUD,timeout=0.2,write_timeout=5)

def drain(timeout=3):
    t0=time.time(); buf=b''
    while time.time()-t0<timeout:
        d=ser.read(4096)
        if d: buf+=d
        if any(p in buf for p in PROMPTS): break
        time.sleep(0.03)
    return buf

def run(c, timeout=6):
    # abort partial line
    ser.write(b'\x03'); time.sleep(0.12); ser.read(4096)
    ser.write(b'\x15'); time.sleep(0.12); ser.read(4096)
    ser.reset_input_buffer()
    ser.write(c.encode()+b'\r')
    t0=time.time(); buf=b''
    while time.time()-t0<timeout:
        d=ser.read(4096)
        if d: buf+=d
        if any(p in buf for p in PROMPTS) and buf.count(b'\n')>=1: break
        time.sleep(0.03)
    return buf.decode('utf-8','replace')

def clean(buf):
    s=buf
    for p in PROMPTS:
        s=s.replace(p.decode(),'')
    return s.strip()

drain()
cmds=[
 'echo MARKER_A',
 'id',
 'cat /system/bin/netwatch.sh',
 'sh -n /system/bin/netwatch.sh; echo SYNTAX_RC=$?',
 'cat /system/bin/install-recovery.sh',
 'ps | grep -E "netwatch|adbd|daemonsu" | grep -v grep',
 'getprop service.adb.tcp.port',
 'getprop persist.sys.usb.config',
 'getprop sys.usb.config',
 'getprop wifi_watchdog_on',
 'settings get global wifi_watchdog_on',
 'ifconfig wlan0',
 'cat /proc/net/tcp | grep -i 15B3',
 'dumpsys package com.yuu.settings | grep -i enabled',
 'su -v',
 'date',
 'echo MARKER_Z',
]
for c in cmds:
    out=run(c)
    print(f'--- {c} ---')
    print(clean(out)[:2500])
    sys.stdout.flush()
ser.close()
