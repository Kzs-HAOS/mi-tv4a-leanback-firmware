#!/usr/bin/env python3
# Write a local file to device via serial using base64 chunks, with per-chunk verification.
import serial, time, base64, sys

PORT='COM15'
def conn():
    s=serial.Serial(PORT,115200,timeout=0.2,write_timeout=5)
    for _ in range(3):
        s.write(b'\x07\x03\x15\x0b\r'); time.sleep(0.2)
    s.write(b'set +o emacs\r'); time.sleep(0.3)
    s.write(b'dmesg -n 1\r'); time.sleep(0.3)
    s.reset_input_buffer()
    return s

def drain(s, wait):
    time.sleep(wait)
    t=time.time(); out=b''
    while time.time()-t<0.4:
        d=s.read(4096)
        if d: out+=d
        time.sleep(0.02)
    return out

def cmd(s, c, wait=0.4):
    s.write(b'\x03\x15'); time.sleep(0.05)  # Ctrl+C, Ctrl+U clear line
    s.write(c.encode()+b'\r')
    return drain(s, wait)

local, remote = sys.argv[1], sys.argv[2]
b64 = base64.b64encode(open(local,'rb').read()).decode()
s=conn()
cmd(s, 'rm -f '+remote, 0.5)
N=100
ok=0
for i in range(0,len(b64),N):
    chunk=b64[i:i+N]
    # use printf %s, base64 chars are safe (A-Za-z0-9+/=)
    expr="printf %s '"+chunk+"' >> "+remote
    for attempt in range(3):
        cmd(s, expr, 0.35)
        # verify total length so far
        out=cmd(s, 'wc -c < '+remote, 0.4).decode('utf-8','replace')
        digits=''.join(ch for ch in out if ch.isdigit())
        cur=int(digits) if digits else -1
        expect=i+N if i+N<len(b64) else len(b64)
        if cur>=expect:
            ok=cur; break
    else:
        print('FAIL at chunk',i,'cur',cur,'expect',expect); break
print('FINAL', ok, 'EXPECT', len(b64))
# decode
out=cmd(s, 'base64 -d '+remote+' > '+remote+'.sh 2>/dev/null; wc -c '+remote+'.sh', 1.0)
print('DECODE', out.decode('utf-8','replace').strip()[-100:])
s.close()
