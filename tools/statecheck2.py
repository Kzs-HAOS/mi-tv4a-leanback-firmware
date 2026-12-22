#!/usr/bin/env python3
"""Deep state check v2: robust line clearing (BEL/Ctrl+C/Ctrl+U/Ctrl+K), verify echo."""
import serial, time, sys

PORT='COM15'; BAUD=115200
PROMPTS=[b'root@matrix:/ #',b'shell@matrix:/ $',b'shell@matrix:/ #',b'root@matrix:/ $']

ser=serial.Serial(PORT,BAUD,timeout=0.2,write_timeout=5)

def has_prompt(buf): return any(p in buf for p in PROMPTS)

def drain(timeout=3):
    t0=time.time(); buf=b''
    while time.time()-t0<timeout:
        d=ser.read(4096)
        if d: buf+=d
        if has_prompt(buf): break
        time.sleep(0.03)
    return buf

def clear():
    for seq in [b'\x07', b'\x03', b'\x15', b'\x0b']:
        ser.write(seq); time.sleep(0.10); ser.read(4096)
    ser.write(b'\r'); time.sleep(0.15); ser.read(4096)

def run(c, timeout=6):
    clear()
    ser.reset_input_buffer()
    ser.write(c.encode()+b'\r')
    t0=time.time(); buf=b''
    while time.time()-t0<timeout:
        d=ser.read(4096)
        if d: buf+=d
        if has_prompt(buf) and buf.count(b'\n')>=1: break
        time.sleep(0.03)
    return buf.decode('utf-8','replace')

def clean(buf):
    for p in PROMPTS: buf=buf.replace(p.decode(),'')
    return buf.strip()

drain()
cmds=[
 'echo ZSTART',
 'getenforce',
 'ls -l /system/bin/setsid /system/xbin/setsid /system/bin/netwatch.sh /system/bin/install-recovery.sh',
 'cat /system/bin/netwatch.sh',
 'ifconfig eth0',
 'getprop | grep -E "dhcp|eth0|wlan0|net"',
 'cat /data/misc/wifi/wpa_supplicant.conf',
 'wpa_cli -i wlan0 status',
 'grep -A6 flash_recovery /init.rc',
 'echo ZEND',
]
for c in cmds:
    out=run(c)
    print(f'--- {c} ---')
    print(clean(out)[:3000])
    sys.stdout.flush()
ser.close()
