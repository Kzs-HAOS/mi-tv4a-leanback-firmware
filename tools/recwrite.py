#!/usr/bin/env python3
"""Fast recovery-shell file writer via base64 chunks with echo verification."""
import serial, time, base64, sys

PORT='COM15'; BAUD=115200

def main():
    local, remote = sys.argv[1], sys.argv[2]
    raw = open(local,'rb').read()
    b64 = base64.b64encode(raw).decode()
    s=serial.Serial(PORT,BAUD,timeout=0.1,write_timeout=10)
    s.reset_input_buffer()
    def cmd(c, wait=0.35):
        for attempt in range(4):
            s.reset_input_buffer()
            s.write(c.encode()); time.sleep(0.2); s.write(b'\r')
            t=time.time(); out=b''
            while time.time()-t<wait:
                d=s.read(4096)
                if d: out+=d
                time.sleep(0.02)
            first=out.split(b'\r\n')[0]
            if c.encode() in first:
                return out
            s.write(b'\x03'); time.sleep(0.15); s.write(b'\r'); time.sleep(0.2)
        return out
    cmd('rm -f '+remote, 0.5)
    N=140
    for i in range(0,len(b64),N):
        chunk=b64[i:i+N]
        expr="echo -n "+chunk+" >> "+remote
        cmd(expr, 0.4)
    # verify size
    out=cmd('wc -c '+remote, 0.6)
    print('WRITE', out.decode('utf-8','replace').strip()[-80:], 'EXPECT', len(b64))
    # decode
    out=cmd('/sbin/busybox base64 -d '+remote+' > '+remote+'.sh', 0.8)
    out=cmd('/sbin/busybox wc -c '+remote+'.sh', 0.6)
    print('DECODE', out.decode('utf-8','replace').strip()[-80:], 'EXPECT', len(raw))
    s.close()

if __name__=='__main__':
    main()
