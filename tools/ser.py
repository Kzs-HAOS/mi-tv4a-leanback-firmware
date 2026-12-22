#!/usr/bin/env python3
"""Robust serial shell: wait for prompt instead of fixed delay."""
import serial, time, sys

PORT='COM15'
BAUD=115200
PROMPT=b'shell@matrix:/ $'
PROMPT_ROOT=b'root@matrix:/ #'

def open_ser():
    return serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)

def drain_until_prompt(ser, timeout=8):
    t0=time.time(); buf=b''
    while time.time()-t0 < timeout:
        d=ser.read(4096)
        if d: buf+=d
        if PROMPT in buf or PROMPT_ROOT in buf:
            break
        time.sleep(0.05)
    return buf

def cmd(ser, c, timeout=8):
    # abort any partial line
    ser.reset_input_buffer()
    ser.write(c.encode()+b'\r')
    t0=time.time(); buf=b''
    while time.time()-t0 < timeout:
        d=ser.read(4096)
        if d: buf+=d
        if (PROMPT in buf or PROMPT_ROOT in buf) and buf.count(b'\r\n')>=1:
            # ensure echo + at least one line received
            break
        time.sleep(0.05)
    return buf.decode('utf-8','replace')

def main():
    args=sys.argv[1:]
    if not args:
        print('usage: ser.py <cmd1> [cmd2 ...]')
        return
    ser=open_ser()
    drain_until_prompt(ser, 3)
    for c in args:
        out=cmd(ser,c)
        # strip command echo (first line) and trailing prompt
        lines=out.split('\r\n')
        body='\r\n'.join(lines[1:]) if lines else out
        body=body.replace(PROMPT.decode(),'').replace(PROMPT_ROOT.decode(),'')
        print(f'--- {c} ---')
        print(body.strip())
    ser.close()

if __name__=='__main__':
    main()
