#!/usr/bin/env python3
"""Robust recovery-shell command runner for COM15 with echo verification."""
import sys, time, serial

PORT = 'COM15'
BAUD = 115200


def main():
    cmds = sys.argv[1:]
    if not cmds:
        print('usage: recsh.py "<cmd>" ["<cmd>" ...]')
        return
    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=10)
    ser.reset_input_buffer()
    for cmd in cmds:
        result = None
        for attempt in range(4):
            ser.reset_input_buffer()
            ser.write(cmd.encode())
            time.sleep(0.25)
            ser.write(b'\r')
            t0 = time.time()
            out = b''
            while time.time() - t0 < 40:
                d = ser.read(4096)
                if d:
                    out += d
                if out.rstrip().endswith(b'# '):
                    break
                time.sleep(0.03)
            first = out.split(b'\r\n')[0]
            if cmd.encode() in first:
                result = out
                break
            print(f'POLLUTED retry {attempt + 1}: {first!r}', flush=True)
            ser.write(b'\x03')
            time.sleep(0.2)
            ser.write(b'\r')
            time.sleep(0.3)
        print(f'--- {cmd} ---', flush=True)
        print((result or out).decode('utf-8', 'replace').strip()[:3000], flush=True)
    ser.close()


if __name__ == '__main__':
    main()
