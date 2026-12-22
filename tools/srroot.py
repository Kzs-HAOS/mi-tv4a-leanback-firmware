import serial, time, sys

PORT = "COM15"
s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=10)
P = [b"root@matrix:/ #", b"root@matrix:/data/misc/wifi #", b"shell@matrix:/ $", b"shell@matrix:/ #"]

def hp(b):
    return any(p in b for p in P)

def drain(t=2):
    t0 = time.time(); b = b""
    while time.time() - t0 < t:
        d = s.read(4096)
        if d: b += d
        if hp(b): break
        time.sleep(0.03)
    return b

def reset():
    for x in [b"\x07", b"\x03", b"\x07", b"\x15", b"\x01", b"\x0b"]:
        s.write(x); time.sleep(0.05); s.read(4096)
    s.write(b"\r"); time.sleep(0.1); s.read(4096)

def slow_send(c):
    for ch in c.encode():
        s.write(bytes([ch])); time.sleep(0.003)
    s.write(b"\r")

def run(c, t=5):
    reset()
    s.reset_input_buffer()
    slow_send(c)
    t0 = time.time(); b = b""; seen = False
    while time.time() - t0 < t:
        d = s.read(4096)
        if d:
            b += d
            if hp(b): seen = True
        elif seen:
            time.sleep(0.08); d2 = s.read(4096)
            if d2: b += d2; continue
            break
        time.sleep(0.03)
    return b.decode("utf-8", "replace")

# wake + su to root
drain(3); reset()
for attempt in range(3):
    reset()
    s.write(b"su\r"); time.sleep(1.5); b = drain(2)
    if b"root@" in b:
        break
print("ROOT OK" if b"root@" in drain(1) else "ROOT FAIL")

for c in sys.argv[1:]:
    out = run(c, 6)
    print("---", c, "---")
    idx = out.find(c)
    body = out[idx+len(c):] if idx >= 0 else out
    print(body[:900].strip())
s.close()
