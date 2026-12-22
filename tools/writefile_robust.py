#!/usr/bin/env python3
"""Write a local file to the TV via `cat > remote` in ONE shot (no per-line retries).

Rationale: per-line echo-verified retries duplicate lines when echo is truncated.
When `cat > file` is running, mksh's line editor is NOT active (cat reads the tty),
so a single bulk write of all lines avoids the I-search pollution entirely.

Usage: writefile_robust.py <remote_path> <local_file>
"""
import serial, time, sys

PORT='COM15'; BAUD=115200
PROMPTS=[b'root@matrix:/ #',b'shell@matrix:/ $',b'shell@matrix:/ #',b'root@matrix:/ $']

ser=serial.Serial(PORT,BAUD,timeout=0.2,write_timeout=10)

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
        ser.write(seq); time.sleep(0.08); ser.read(4096)
    ser.write(b'\r'); time.sleep(0.12); ser.read(4096)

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

remote=sys.argv[1]; local=sys.argv[2]
raw=open(local,'rb').read().replace(b'\r\n',b'\n')
# Ensure trailing newline
if not raw.endswith(b'\n'): raw+=b'\n'

drain()
print('RM:',clean(run('rm -f '+remote)))
print('CAT_START:',clean(run('cat > '+remote))[:120])
# Bulk write all lines at once; 0.02s per line to stay under tty buffer
ser.reset_input_buffer()
for line in raw.split(b'\n'):
    if line:
        ser.write(line+b'\r')
        time.sleep(0.05)
ser.write(b'\x04')  # EOF
time.sleep(0.6)
ser.read(8192)
print('WC:',clean(run('wc -l '+remote)))
print('SYNTAX:',clean(run('sh -n '+remote+'; echo RC=$?')))
print('CHMOD:',clean(run('chmod 755 '+remote+'; ls -l '+remote)))
print('CAT:',clean(run('cat '+remote))[:1500])
ser.close()
