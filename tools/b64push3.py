#!/usr/bin/env python3
"""Transfer file via base64 appended with echo 'CHUNK' >> file (single-quoted, safe)."""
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
def run(c,t=6):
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
chunks=[b64[i:i+64] for i in range(0,len(b64),64)]
print(f'local md5={local_md5} bytes={len(data)} chunks={len(chunks)}',flush=True)

drain()
b64f=remote+'.b64'
for attempt in range(5):
    run('rm -f '+b64f+' '+remote)
    for ch in chunks:
        run("echo '"+ch+"' >> "+b64f, t=3)
    run('base64 -d -i '+b64f+' > '+remote)
    run('chmod '+mode+' '+remote)
    out=run('md5sum '+remote, t=6)
    got=''
    for tok in out.split():
        if len(tok)==32 and all(c in '0123456789abcdef' for c in tok):
            got=tok; break
    print(f'attempt {attempt+1}: remote md5={got} match={got==local_md5}',flush=True)
    if got==local_md5:
        print('SUCCESS',remote,flush=True)
        ser.close(); sys.exit(0)
    print('  wc:',cl(run('wc -c '+remote+' '+b64f))[:180],flush=True)
print('FAILED after retries')
ser.close()
