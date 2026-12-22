#!/usr/bin/env python3
"""Test that adbd can be killed and restarted via ctl.start in Permissive mode."""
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
def run(c,t=6):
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
steps=[
 ('BEFORE','ps | grep adbd | grep -v grep; grep -i 15B3 /proc/net/tcp'),
 ('KILL','kill $(pidof adbd); sleep 1; ps | grep adbd | grep -v grep; echo KILLED_RC=$?'),
 ('CHECK_DEAD','ps | grep adbd | grep -v grep; grep -i 15B3 /proc/net/tcp; echo CHECKDONE'),
 ('RESTART','setprop ctl.start adbd; sleep 2; ps | grep adbd | grep -v grep; grep -i 15B3 /proc/net/tcp; echo RESTARTDONE'),
]
for name,c in steps:
    print(f'=== {name} ===');print(cl(run(c))[:2000]);sys.stdout.flush()
ser.close()
