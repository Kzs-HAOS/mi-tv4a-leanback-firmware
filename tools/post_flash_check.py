#!/usr/bin/env python3
"""Wait for Android shell after boot, then run short diagnostic commands."""
import sys, time, serial

PORT = 'COM15'
BAUD = 115200
PROMPTS = (b'shell@matrix:/ $', b'root@matrix:/ #')


def main():
    ser = serial.Serial(PORT, BAUD, timeout=0.2, write_timeout=5)
    cmds = sys.argv[1:] or [
        'id',
        'su -v',
        'su -V',
        'getprop ro.root.status',
        'getprop service.adb.tcp.port',
        'ls -l /system/xbin/su /system/bin/su /system/xbin/daemonsu',
        'ps',
    ]
    t0 = time.time()
    buf = b''
    while time.time() - t0 < 180:
        d = ser.read(4096)
        if d:
            buf += d
            if any(p in buf for p in PROMPTS):
                break
        time.sleep(0.05)
    else:
        print('BOOT_TIMEOUT')
        print(buf[-2000:].decode('utf-8', 'replace'))
        ser.close()
        return
    print('BOOTED')
    for c in cmds:
        ser.reset_input_buffer()
        ser.write(c.encode() + b'\r')
        t1 = time.time()
        out = b''
        while time.time() - t1 < 12:
            d = ser.read(4096)
            if d:
                out += d
                if any(p in out.split(b'\r\n')[-1] for p in PROMPTS):
                    break
            time.sleep(0.05)
        text = out.decode('utf-8', 'replace')
        print(f'--- {c} ---')
        print(text.strip())
    ser.close()


if __name__ == '__main__':
    main()
