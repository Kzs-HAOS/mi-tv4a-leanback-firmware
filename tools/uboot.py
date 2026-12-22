#!/usr/bin/env python3
"""Minimal Amlogic U-Boot serial console helper (COM15, 115200)."""
import sys, time, serial

PORT = 'COM15'
BAUD = 115200
PROMPT = b'txl_matrix#'


def open_ser():
    return serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)


def wait_prompt(ser, timeout=10):
    t0 = time.time()
    buf = b''
    while time.time() - t0 < timeout:
        d = ser.read(4096)
        if d:
            buf += d
            if buf.rstrip().endswith(PROMPT):
                return buf
        time.sleep(0.02)
    return buf


def main():
    args = sys.argv[1:]
    ser = open_ser()
    try:
        if not args or args[0] == 'check':
            ser.reset_input_buffer()
            ser.write(b'\r')
            out = wait_prompt(ser, 8)
            print(out.decode('utf-8', 'replace'))
            print('UBOOT_READY' if PROMPT in out else 'NO_PROMPT')
        elif args[0] == 'cmd':
            cmd = ' '.join(args[1:])
            ser.reset_input_buffer()
            ser.write(cmd.encode() + b'\r')
            out = wait_prompt(ser, 90)
            print(out.decode('utf-8', 'replace'))
            print('PROMPT_OK' if out.rstrip().endswith(PROMPT) else 'PROMPT_TIMEOUT')
        elif args[0] == 'raw':
            secs = float(args[1]) if len(args) > 1 else 3.0
            t0 = time.time()
            buf = b''
            while time.time() - t0 < secs:
                d = ser.read(4096)
                if d:
                    buf += d
                time.sleep(0.02)
            print(buf.decode('utf-8', 'replace'))
    finally:
        ser.close()


if __name__ == '__main__':
    main()
