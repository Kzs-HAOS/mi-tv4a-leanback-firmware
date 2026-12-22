#!/usr/bin/env python3
# Robust serial command/file writer for mksh on Android TV.
import serial, time, sys, os

PORT = 'COM15'
BAUD = 115200

def connect():
    s = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)
    # hard reset the line: BEL, Ctrl+C, Ctrl+U, Ctrl+K, Enter
    for _ in range(3):
        s.write(b'\x07\x03\x15\x0b\r'); time.sleep(0.25)
    s.write(b'set +o emacs\r'); time.sleep(0.3)
    s.reset_input_buffer()
    return s

def cmd(s, c, wait=3, clean=True):
    if clean:
        s.write(b'\x03\x15'); time.sleep(0.08)
    s.reset_input_buffer()
    s.write(c.encode() + b'\r')
    time.sleep(0.2)
    t = time.time(); out = b''
    while time.time() - t < wait:
        d = s.read(4096)
        if d: out += d
        time.sleep(0.02)
    return out.decode('utf-8', 'replace')

def write_file_b64(s, b64, remote):
    # remove file
    cmd(s, 'rm -f ' + remote, 1)
    # write in chunks using printf %s
    N = 120
    for i in range(0, len(b64), N):
        chunk = b64[i:i+N]
        # avoid special chars issues: base64 is alnum+/= only, safe
        cmd(s, "printf '%%s' '%s' >> %s" % (chunk, remote), 1)
    return cmd(s, 'wc -c ' + remote, 2)

if __name__ == '__main__':
    s = connect()
    mode = sys.argv[1]
    if mode == 'cmd':
        print(cmd(s, ' '.join(sys.argv[2:]), 4))
    elif mode == 'put':
        local, remote = sys.argv[2], sys.argv[3]
        import base64
        b64 = base64.b64encode(open(local, 'rb').read()).decode()
        print(write_file_b64(s, b64, remote))
    s.close()
