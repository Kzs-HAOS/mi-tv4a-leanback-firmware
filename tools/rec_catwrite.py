#!/usr/bin/env python3
"""Write a script file line-by-line via cat heredoc on recovery shell, echo-verified."""
import serial, time, sys

PORT='COM15'; BAUD=115200
s=serial.Serial(PORT,BAUD,timeout=0.1,write_timeout=10)

def cmd(c, wait=0.3):
    """Send cmd, verify echo in first line; retry by re-sending (no Ctrl+C, no Ctrl+U)."""
    for a in range(4):
        s.reset_input_buffer()
        s.write(c.encode()); time.sleep(0.2); s.write(b'\r')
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
    lines=open(lines_file,encoding='utf-8').read().splitlines()
    # clear any pending state
    for _ in range(3):
        s.write(b'\r'); time.sleep(0.15)
    s.reset_input_buffer()
    ok,_=cmd('rm -f '+remote,0.4)
    print('rm',ok)
    ok,_=cmd('cat > '+remote,0.4)
    print('cat',ok)
    fails=[]
    for i,l in enumerate(lines):
        if l=='':
            continue
        ok,out=cmd(l,0.3)
        if not ok:
            fails.append((i,l))
    print('fails',fails)
    s.write(b'\x04'); time.sleep(0.6)
    # verify
    ok,out=cmd('/sbin/busybox wc -l '+remote,0.6)
    print('wc',out.decode('utf-8','replace').strip()[-90:])
    s.close()

if __name__=='__main__':
    main()
