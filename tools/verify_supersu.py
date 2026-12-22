#!/usr/bin/env python3
"""Verify SuperSU auto-elevation after boot using short serial commands.

Design rules (learned from prior pollution incidents):
  - One whole-line write per command, no per-character sending.
  - Short commands only; avoid pipes/subshells/special chars.
  - Reset input buffer before each command.
  - Detect prompt to decide completion; on timeout send Ctrl+C to recover.
  - Print raw bytes so any pollution is visible.
"""
import serial, time, sys

PORT = 'COM15'
BAUD = 115200
PROMPT = b'shell@matrix:/ $'
PROMPT_ROOT = b'root@matrix:/ #'


def wait_prompt(ser, timeout=8):
    t0 = time.time()
    buf = b''
    while time.time() - t0 < timeout:
        d = ser.read(4096)
        if d:
            buf += d
        if PROMPT in buf or PROMPT_ROOT in buf:
            break
        time.sleep(0.03)
    return buf


def send(ser, c, timeout=6):
    ser.reset_input_buffer()
    ser.write(c.encode() + b'\r')
    t0 = time.time()
    buf = b''
    done = False
    while time.time() - t0 < timeout:
        d = ser.read(4096)
        if d:
            buf += d
        if (PROMPT in buf or PROMPT_ROOT in buf) and buf.count(b'\n') >= 1:
            done = True
            break
        time.sleep(0.03)
    if not done:
        # recover from a hung/partial line without disturbing the shell
        ser.write(b'\x03')  # Ctrl+C
        time.sleep(0.3)
        ser.read(4096)
        ser.write(b'\r')
        time.sleep(0.2)
        ser.read(4096)
    return buf, done


def clean(buf):
    s = buf.decode('utf-8', 'replace')
    s = s.replace(PROMPT.decode(), '').replace(PROMPT_ROOT.decode(), '')
    return s.strip()


def main():
    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)
    init = wait_prompt(ser, 10)
    print('INIT tail:', repr(init[-160:]))
    if PROMPT not in init and PROMPT_ROOT not in init:
        print('WARN: no prompt seen; shell may be busy/hung')

    # disable line editing first to reduce pollution risk
    send(ser, 'set +o emacs', 4)
    send(ser, 'stty -echo', 4)

    cmds = sys.argv[1:] if len(sys.argv) > 1 else [
        'id',
        'echo A',
        'ps|grep su',
        '/system/xbin/su -v',
        '/system/xbin/su -c id',
        'getenforce',
    ]
    for c in cmds:
        out, done = send(ser, c, 6)
        print(f'--- {c} --- (done={done})')
        print(clean(out))
        time.sleep(0.2)
    ser.close()


if __name__ == '__main__':
    main()
