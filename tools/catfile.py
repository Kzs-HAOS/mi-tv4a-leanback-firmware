import serial, time, sys

PORT = "COM15"
s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=5)
P = [b"root@matrix:/ #", b"root@matrix:/data/misc/wifi #", b"shell@matrix:/ $"]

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

path = sys.argv[1]
outfile = sys.argv[2] if len(sys.argv) > 2 else "catout.txt"

drain(3)
reset()
b0 = drain(2)
if b"shell@" in b0:
    s.write(b"su\r"); time.sleep(1); drain(2)

best = b""
for attempt in range(8):
    reset()
    s.reset_input_buffer()
    slow_send("cat " + path)
    t0 = time.time(); b = b""; seen = False
    while time.time() - t0 < 4:
        d = s.read(4096)
        if d:
            b += d
            if hp(b): seen = True
        elif seen:
            time.sleep(0.1); d2 = s.read(4096)
            if d2: b += d2; continue
            break
        time.sleep(0.03)
    txt = b.decode("utf-8", "replace")
    if "<WifiConfiguration>" in txt or "<NetworkList>" in txt or "<?xml" in txt:
        best = b
        break
    best = b

open(outfile, "wb").write(best)
print("LEN", len(best))
print(best.decode("utf-8", "replace")[:2000])
s.close()
