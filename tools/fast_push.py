#!/usr/bin/env python3
"""Fast file push over Android serial shell via base64, whole-line writes."""
import sys, os, time, base64, serial

PORT = 'COM15'
BAUD = 115200

def main():
    local = sys.argv[1]
    remote = sys.argv[2] if len(sys.argv) > 2 else '/data/local/tmp/payload'
    chunk = int(sys.argv[3]) if len(sys.argv) > 3 else 500

    data = open(local, 'rb').read()
    b64 = base64.b64encode(data).decode()
    print(f'PUSH {len(data)} bytes -> {remote}, b64={len(b64)}, chunk={chunk}', flush=True)

    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=10)
    ser.reset_input_buffer()

    def drain(t=0.2):
        time.sleep(t)
        ser.reset_input_buffer()

    def cmd(line, wait=0.15):
        ser.reset_input_buffer()
        ser.write((line + '\r').encode())
        time.sleep(wait)
        buf = b''
        t = time.time()
        while time.time() - t < wait:
            d = ser.read(4096)
            if d:
                buf += d
        return buf

    drain(0.5)
    cmd('echo PUSH_READY', 0.5)
    cmd(f'rm -f {remote}.b64', 0.3)
    # create empty file
    cmd(f': > {remote}.b64', 0.3)

    total = len(b64)
    n = 0
    for i in range(0, total, chunk):
        part = b64[i:i+chunk]
        cmd(f"printf %s '{part}' >> {remote}.b64", 0.12)
        n += 1
        if n % 20 == 0:
            print(f'  {i+len(part)}/{total}', flush=True)

    cmd(f'base64 -d {remote}.b64 > {remote}', 1.0)
    cmd(f'chmod 755 {remote}', 0.3)
    out = cmd(f'ls -l {remote}; md5sum {remote}', 1.0)
    print('=== REMOTE ===', flush=True)
    print(out.decode(errors='replace'), flush=True)
    import hashlib
    print('=== LOCAL MD5 ===', hashlib.md5(data).hexdigest(), flush=True)
    ser.close()
    print('PUSH_DONE', flush=True)

if __name__ == '__main__':
    main()
