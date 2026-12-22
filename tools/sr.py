#!/usr/bin/env python3
"""Clean serial command runner: reset line, send command, drain fully (incl. post-prompt output)."""
import serial, time, sys
PORT='COM15'; BAUD=115200
PROMPTS=[b'root@matrix:/ #',b'shell@matrix:/ $',b'shell@matrix:/ #',b'root@matrix:/ $']
ser=serial.Serial(PORT,BAUD,timeout=0.2,write_timeout=5)
def hp(b): return any(p in b for p in PROMPTS)
def drain(t=2):
    t0=time.time();b=b''
    while time.time()-t0<t:
        d=ser.read(4096)
        if d:b+=d
        if hp(b):break
        time.sleep(0.03)
    return b
def run(c,t=6):
    # clear partial line
    ser.write(b'\x15'); time.sleep(0.1); ser.read(4096)
    ser.write(b'\r'); time.sleep(0.15); drain(1)
    ser.reset_input_buffer()
    ser.write(c.encode()+b'\r')
    t0=time.time(); b=b''; seen=False
    while time.time()-t0<t:
        d=ser.read(4096)
        if d:
            b+=d
            if hp(b): seen=True
        elif seen:
            # wait a bit for trailing output after prompt
            time.sleep(0.15)
            d2=ser.read(4096)
            if d2: b+=d2; continue
            break
        time.sleep(0.03)
    return b.decode('utf-8','replace')
def cl(b):
    for p in PROMPTS:b=b.replace(p.decode(),'')
    return b.strip()
drain()
for c in sys.argv[1:]:
    print(f'--- {c} ---')
    print(cl(run(c))[:2500])
    sys.stdout.flush()
ser.close()
