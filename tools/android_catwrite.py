#!/usr/bin/env python3
"""Write a script file line-by-line via cat heredoc on Android/recovery shell, echo-verified."""
import serial, time, sys

PORT='COM15'; BAUD=115200
s=serial.Serial(PORT,BAUD,timeout=0.1,write_timeout=10)

def cmd(c, wait=0.3):
    for a in range(3):
        s.reset_input_buffer()
        s.write(c.encode()); time.sleep(0.18); s.write(b'\r')
        t=time.time(); out=b''
        while time.time()-t<wait:
            d=s.read(4096)
            if d: out+=d
            time.sleep(0.02)
        if c.encode() in out.split(b'\r\n')[0]:
            return True, out
    return False, out

def main():
    remote=sys.argv[1]
    lines_file=sys.argv[2]
    lines=[l for l in open(lines_file,encoding='utf-8').read().splitlines() if l.strip()]
    # reset shell
    for _ in range(3):
        s.write(b'\x07\x03\x15\x0b\r'); time.sleep(0.2)
    s.reset_input_buffer()
    ok,_=cmd('rm -f '+remote,0.4)
    print('rm',ok)
    ok,_=cmd('cat > '+remote,0.4)
    print('cat',ok)
    fails=[]
    for i,l in enumerate(lines):
        ok,out=cmd(l,0.3)
        if not ok:
            fails.append((i,l))
    s.write(b'\x04'); time.sleep(0.5)
    print('fails',fails)
    ok,out=cmd('wc -l '+remote,0.6)
    print('wc',out.decode('utf-8','replace').strip()[-90:],'EXPECT',len(lines))
    ok,out=cmd('sh -n '+remote,0.6)
    print('syntax',out.decode('utf-8','replace').strip()[-120:])
    s.close()

if __name__=='__main__':
    main()
