#!/usr/bin/env python3
"""Transfer a file to the TV via base64 over COM15 with md5 verification.

Strategy:
  - base64 content has NO shell metachars/spaces -> safe over serial
  - write each base64 chunk via `cat >> file.b64` in one bulk shot
  - tty may alter a few bytes; use base64 -d -i (ignore non-alphabetic)
  - verify md5sum of decoded file; retry whole transfer up to N times
"""
import serial, time, sys, base64, hashlib

PORT='COM15'; BAUD=115200
PROMPTS=[b'root@matrix:/ #',b'shell@matrix:/ $',b'shell@matrix:/ #',b'root@matrix:/ $']
ser=serial.Serial(PORT,BAUD,timeout=0.2,write_timeout=10)

def hp(b): return any(p in b for p in PROMPTS)
def drain(t=3):
    t0=time.time(); b=b''
    while time.time()-t0<t:
        d=ser.read(4096)
        if d: b+=d
        if hp(b): break
        time.sleep(0.03)
    return b
def clear():
    for s in [b'\x07',b'\x03',b'\x15',b'\x0b']:
        ser.write(s); time.sleep(0.08); ser.read(4096)
    ser.write(b'\r'); time.sleep(0.12); ser.read(4096)
def run(c,t=8):
    clear(); ser.reset_input_buffer(); ser.write(c.encode()+b'\r')
    t0=time.time(); b=b''
    while time.time()-t0<t:
        d=ser.read(4096)
        if d: b+=d
        if hp(b) and b.count(b'\n')>=1: break
        time.sleep(0.03)
    return b.decode('utf-8','replace')
def cl(b):
    for p in PROMPTS: b=b.replace(p.decode(),'')
    return b.strip()

remote=sys.argv[1]; local=sys.argv[2]
mode = sys.argv[3] if len(sys.argv)>3 else '755'
data=open(local,'rb').read()
local_md5=hashlib.md5(data).hexdigest()
b64=base64.b64encode(data).decode()
# wrap at 76 chars, no spaces
chunks=[b64[i:i+76] for i in range(0,len(b64),76)]
print(f'local md5={local_md5} bytes={len(data)} b64chunks={len(chunks)}')

drain()
b64f=remote+'.b64'
for attempt in range(6):
    run('rm -f '+b64f+' '+remote)
    run('cat > '+b64f)
    ser.reset_input_buffer()
    for ch in chunks:
        ser.write(ch.encode()+b'\r')
        time.sleep(0.04)
    ser.write(b'\x04'); time.sleep(0.5); ser.read(8192)
    # decode
    run('base64 -d -i '+b64f+' > '+remote)
    run('chmod '+mode+' '+remote)
    out=run('md5sum '+remote, t=6)
    got=''
    for tok in out.split():
        if len(tok)==32 and all(c in '0123456789abcdef' for c in tok):
            got=tok; break
    print(f'attempt {attempt+1}: remote md5={got} match={got==local_md5}')
    if got==local_md5:
        print('SUCCESS', remote)
        ser.close()
        sys.exit(0)
    # show what we got for diagnosis
    print('  wc:', cl(run('wc -c '+remote+' '+b64f))[:200])
print('FAILED after retries')
ser.close()
