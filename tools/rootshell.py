#!/usr/bin/env python3
"""Interactive root shell via minisu, with robust prompt detection.

Enters root shell with /sbin/su, runs a list of commands, exits.
Prompt detection: look for '#' root prompt or '$' shell prompt at line end.
"""
import serial, time, sys

PORT = 'COM15'
BAUD = 115200


def wait_prompt(ser, timeout=8, want_root=False):
    t0 = time.time()
    buf = b''
    while time.time() - t0 < timeout:
        d = ser.read(4096)
        if d:
            buf += d
        tail = buf[-40:]
        if want_root:
            if b'root@matrix' in tail and b'#' in tail:
                break
        else:
            if (b'shell@matrix' in tail or b'root@matrix' in tail) and (b'$' in tail or b'#' in tail):
                break
        time.sleep(0.03)
    return buf


def send(ser, c, timeout=8, want_root=False):
    ser.reset_input_buffer()
    ser.write(c.encode() + b'\r')
    buf = wait_prompt(ser, timeout, want_root)
    return buf


def clean(buf):
    s = buf.decode('utf-8', 'replace')
    return s.strip()


def main():
    cmds = sys.argv[1:]
    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)
    time.sleep(0.3)
    ser.read(8192)

    # enter root shell
    ser.reset_input_buffer()
    ser.write(b'/sbin/su\r')
    rb = wait_prompt(ser, 8, want_root=True)
    print('ROOT PROMPT:', repr(rb[-60:]))

    for c in cmds:
        out = send(ser, c, 10, want_root=True)
        print(f'--- {c} ---')
        print(clean(out))

    ser.write(b'exit\r')
    time.sleep(0.4)
    ser.read(8192)
    ser.close()


if __name__ == '__main__':
    main()
