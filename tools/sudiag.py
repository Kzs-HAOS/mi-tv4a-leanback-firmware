import serial, time, sys

PORT = "COM15"
s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=5)

def hp(b):
    return b"root@matrix" in b or b"shell@matrix" in b

def drain(t=2):
    t0 = time.time(); b = b""
    while time.time() - t0 < t:
        d = s.read(4096)
        if d: b += d
        time.sleep(0.03)
    return b

def reset():
    for x in [b"\x07", b"\x03", b"\x07", b"\x15", b"\x01", b"\x0b"]:
        s.write(x); time.sleep(0.05); s.read(4096)
    s.write(b"\r"); time.sleep(0.1); s.read(4096)

def slow_send(c):
    for ch in c.encode():
        s.write(bytes([ch])); time.sleep(0.004)
    s.write(b"\r")

def read_for(t=4):
    t0 = time.time(); b = b""
    while time.time() - t0 < t:
        d = s.read(4096)
        if d: b += d
        time.sleep(0.03)
    return b

reset()
drain(2)
print("=== 初始状态 ===")
slow_send("id")
print(drain(3).decode("utf-8","replace"))

cmd = sys.argv[1] if len(sys.argv) > 1 else "/system/xbin/su"
print("=== 执行提权: %s ===" % cmd)
reset(); drain(1)
slow_send(cmd)
out = read_for(5)
print(out.decode("utf-8","replace"))

print("=== 提权后 id ===")
slow_send("id; echo MARKER_$?")
print(drain(4).decode("utf-8","replace"))

print("=== 提权后 whoami ===")
slow_send("whoami")
print(drain(3).decode("utf-8","replace"))
s.close()
