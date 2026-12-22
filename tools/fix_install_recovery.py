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

# remount rw
for attempt in range(5):
    send('mount -o remount,rw /system', 2)
    t = send('touch /system/bin/.rwtest', 2)
    if 'Read-only' not in t and 'not found' not in t and '\x07' not in t:
        send('rm /system/bin/.rwtest', 2)
        print('RW OK'); break
    recover()

send('cd /system/bin', 2)

# truncate
for attempt in range(5):
    send('echo -n > install-recovery.sh', 2)
    v = send('wc -c install-recovery.sh', 2)
    if '0 install-recovery.sh' in v:
        print('truncated'); break
    recover()

# write two lines
lines = ['#!/system/bin/sh', '/system/xbin/su --auto-daemon &']
for ln in lines:
    q = "echo '" + ln + "' >> install-recovery.sh"
    done = False
    for attempt in range(8):
        send(q, 2)
        v = send('tail -1 install-recovery.sh', 2)
        body = [l for l in v.split('\r\n') if l.strip() and 'tail -1' not in l]
        actual = body[-1].strip() if body else ''
        if actual == ln:
            print('wrote:', ln); done = True; break
        send('sed -i "$d" install-recovery.sh', 2)
        recover()
    if not done:
        print('FAILED:', ln)

print('=== FULL ===')
print(repr(send('cat install-recovery.sh', 4)[-300:]))
ser.close()
