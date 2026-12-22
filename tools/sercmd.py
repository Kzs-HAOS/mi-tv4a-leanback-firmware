#!/usr/bin/env python3
"""Robust serial command runner for the TV shell.

Rules:
  - Clear any partial line (Ctrl+C, Ctrl+U) before each command.
  - One whole-line write per command.
  - Wait for prompt; on timeout, recover and report.
  - Print raw bytes for diagnosis.
Usage: sercmd.py "cmd1" "cmd2" ...
"""
import serial, time, sys

PORT = 'COM15'
BAUD = 115200
PROMPTS = [b'shell@matrix:/ $', b'root@matrix:/ #', b'shell@matrix:/ #', b'root@matrix:/ $']


def read_until_prompt(ser, timeout):
    t0 = time.time()
    buf = b''
    while time.time() - t0 < timeout:
        d = ser.read(4096)
        if d:
            buf += d
        if any(p in buf for p in PROMPTS):
            break
        time.sleep(0.03)
    return buf


def clear_line(ser):
    ser.write(b'\x03')  # Ctrl+C
    time.sleep(0.15)
    ser.read(4096)
    ser.write(b'\x15')  # Ctrl+U (kill line)
    time.sleep(0.15)
    ser.read(4096)


def run(ser, c, timeout):
    clear_line(ser)
    ser.reset_input_buffer()
    ser.write(c.encode() + b'\r')
    t0 = time.time()
    buf = b''
    done = False
    while time.time() - t0 < timeout:
        d = ser.read(4096)
        if d:
            buf += d
        if any(p in buf for p in PROMPTS) and buf.count(b'\n') >= 1:
            done = True
            break
        time.sleep(0.03)
    return buf, done


def clean(buf):
    s = buf.decode('utf-8', 'replace')
    for p in PROMPTS:
        s = s.replace(p.decode(), '')
    return s.strip()


def main():
    cmds = sys.argv[1:]
    if not cmds:
        print('usage: sercmd.py "cmd1" "cmd2" ...')
        return
    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)
    read_until_prompt(ser, 5)
    for c in cmds:
        out, done = run(ser, c, 8)
        print(f'--- {c} --- (done={done})')
        print(clean(out))
        time.sleep(0.1)
    ser.close()


if __name__ == '__main__':
    main()
