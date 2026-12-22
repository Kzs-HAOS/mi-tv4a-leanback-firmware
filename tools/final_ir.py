import serial, time
ser = serial.Serial('COM15', 115200, timeout=0.2, write_timeout=5)
def send(c, w=4):
    ser.reset_input_buffer()
    ser.write((c + '\r').encode())
    t0 = time.time(); buf = b''
    while time.time() - t0 < w:
        d = ser.read(8192)
        if d: buf += d
        time.sleep(0.05)
    return buf.decode('utf-8', 'replace')
def recover():
    for s in [b'\x03', b'\x15', b'\x03', b'\r']:
        ser.write(s); time.sleep(0.2)
    ser.reset_input_buffer()

# ensure root shell
send('/sbin/su', 2)
# remount rw
for a in range(5):
    send('mount -o remount,rw /system', 2)
    t = send('touch /system/bin/.t', 2)
    if 'Read-only' not in t and 'not found' not in t and '\x07' not in t:
        send('rm /system/bin/.t', 2); print('RW OK'); break
    recover()
send('cd /system/bin', 2)
# write script: kill stale daemon, wait, start via su
cmd = "printf '#!/system/bin/sh\\nsleep 3\\npkill daemonsu\\nsleep 1\\n/system/xbin/su --auto-daemon &\\n' > install-recovery.sh"
for a in range(6):
    send(cmd, 2)
    v = send('wc -c install-recovery.sh', 2)
    body = [l for l in v.split('\r\n') if l.strip() and 'wc -c' not in l]
    sz = body[-1].strip() if body else ''
    if sz.isdigit() and 50 < int(sz) < 90:
        print('written size', sz); break
    recover()
send('chmod 755 install-recovery.sh', 2)
print('=== content ===')
print(repr(send('cat install-recovery.sh', 4)[-400:]))
send('mount -o remount,ro /system', 2)
ser.close()
