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

# We're in /system/bin, /system is rw
# Use awk to dedupe: keep first shebang and first su line
# Simpler: truncate and use printf with octal escapes to avoid quote/pollution issues
# Write via a single 'cat' heredoc-free approach using printf
cmd = "printf '#!/system/bin/sh\\n/system/xbin/su --auto-daemon &\\n' > install-recovery.sh"
for attempt in range(6):
    send(cmd, 2)
    v = send('wc -l install-recovery.sh', 2)
    # check line count == 2
    body = [l for l in v.split('\r\n') if l.strip() and 'wc -l' not in l]
    cnt = body[-1].strip() if body else ''
    if cnt == '2':
        print('written, lines=2')
        break
    recover()
print('=== FULL ===')
print(repr(send('cat install-recovery.sh', 4)[-300:]))
print('=== chmod ===')
send('chmod 755 install-recovery.sh', 2)
print(repr(send('ls -l install-recovery.sh', 2)[-150:]))
ser.close()
