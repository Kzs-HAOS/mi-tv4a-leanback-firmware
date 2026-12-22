#!/usr/bin/env python3
"""Recover serial shell state and run diagnostic commands."""
import sys, time, serial

PORT = 'COM15'
BAUD = 115200

def main():
    cmds = sys.argv[1:] or ['echo SHELL_OK']
    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=10)
    ser.reset_input_buffer()

    def drain(t=0.3):
        time.sleep(t)
        ser.reset_input_buffer()

    def cmd(line, wait=0.6):
        ser.reset_input_buffer()
        ser.write((line + '\r').encode())
        time.sleep(wait)
        buf = b''
        t = time.time()
        while time.time() - t < wait:
            d = ser.read(4096)
            if d:
                buf += d
        return buf.decode(errors='replace')

    # Recover from any pager/search/interactive state
    for _ in range(3):
        ser.write(b'\x1b')
        time.sleep(0.1)
        ser.write(b'\x03')
        time.sleep(0.1)
    ser.write(b'\r')
    drain(0.5)
    cmd('echo RECOVERED', 0.5)

    for c in cmds:
        out = cmd(c, 0.8)
        print(f'=== {c} ===', flush=True)
        print(out, flush=True)

    ser.close()

if __name__ == '__main__':
    main()
