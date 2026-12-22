import serial, time, sys

PORT = "COM15"
APK = sys.argv[1] if len(sys.argv) > 1 else "/data/local/tmp/trime2.apk"
s = serial.Serial(PORT, 115200, timeout=0.3, write_timeout=5)

def drain(t=2):
    t0 = time.time(); b = b""
    while time.time() - t0 < t:
        d = s.read(4096)
        if d: b += d
        time.sleep(0.03)
    return b

# 清行 + 回车拿 prompt
for x in [b"\x03", b"\x07", b"\x15", b"\r"]:
    s.write(x); time.sleep(0.1)
drain(1)

cmd = f"pm install -r {APK}".encode()
print("SEND:", cmd.decode(), flush=True)
for ch in cmd:
    s.write(bytes([ch])); time.sleep(0.004)
s.write(b"\r")

# 等待安装完成，最长 240s，实时打印
t0 = time.time(); b = b""
last_print = t0
while time.time() - t0 < 240:
    d = s.read(4096)
    if d:
        b += d
        txt = d.decode("utf-8", "replace")
        print(txt, end="", flush=True)
    if b"Success" in b or b"Failure" in b or b"returned" in b.lower():
        break
    time.sleep(0.1)

print("\n--- FINAL ---", flush=True)
print(b.decode("utf-8", "replace")[-500:], flush=True)
s.close()
