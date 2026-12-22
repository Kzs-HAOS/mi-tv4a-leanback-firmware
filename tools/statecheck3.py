#!/usr/bin/env python3
"""Check adbd service def, wifi association, settings package, wpa_cli availability."""
import serial, time, sys
PORT='COM15'; BAUD=115200
PROMPTS=[b'root@matrix:/ #',b'shell@matrix:/ $',b'shell@matrix:/ #',b'root@matrix:/ $']
ser=serial.Serial(PORT,BAUD,timeout=0.2,write_timeout=5)
def hp(b): return any(p in b for p in PROMPTS)
def drain(t=3):
    t0=time.time();b=b''
    while time.time()-t0<t:
        d=ser.read(4096)
        if d:b+=d
        if hp(b):break
        time.sleep(0.03)
    return b
def clear():
    for s in [b'\x07',b'\x03',b'\x15',b'\x0b']:
        ser.write(s);time.sleep(0.08);ser.read(4096)
    ser.write(b'\r');time.sleep(0.12);ser.read(4096)
def run(c,t=8):
    clear();ser.reset_input_buffer();ser.write(c.encode()+b'\r')
    t0=time.time();b=b''
    while time.time()-t0<t:
        d=ser.read(4096)
        if d:b+=d
        if hp(b) and b.count(b'\n')>=1:break
        time.sleep(0.03)
    return b.decode('utf-8','replace')
def cl(b):
    for p in PROMPTS:b=b.replace(p.decode(),'')
    return b.strip()
drain()
cmds=[
 'echo QSTART',
 'grep -A8 "service adbd" /init.rc',
 'ls -l /system/bin/wpa_cli /system/xbin/wpa_cli /system/bin/svc',
 'wpa_cli -p /data/misc/wifi/sockets -i wlan0 status',
 'dumpsys wifi | grep -i -E "mWifiInfo|Supplicant state|mConnectionInfo|SSID:|ASSOCIATION_REJECTION|frequency" | head -20',
 'dumpsys package com.yuu.settings | grep -i -E "enabled=|MainActivity|versionName" | head -20',
 'pm list packages | grep -i -E "settings|starter|yuu"',
 'getprop ctl.start',
 'echo QEND',
]
for c in cmds:
    print(f'--- {c} ---'); print(cl(run(c))[:3000]); sys.stdout.flush()
ser.close()
