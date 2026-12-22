import serial, time, sys

PORT = "COM15"
cmd = sys.argv[1] if len(sys.argv) > 1 else "dumpsys wifi"
outfile = sys.argv[2] if len(sys.argv) > 2 else "dumpsys_wifi.txt"
WAIT = float(sys.argv[3]) if len(sys.argv) > 3 else 20.0

s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=5)
P = [b"root@matrix:/ #", b"shell@matrix:/ $", b"shell@matrix:/ #"]

def hp(b):
    return any(p in b for p in P)

def drain(t=3):
    t0 = time.time(); b = b""
    while time.time() - t0 < t:
        d = s.read(4096)
        if d:
            b += d
        if hp(b):
            break
        time.sleep(0.03)
    return b

# clean line
for x in [b"\x07", b"\x03", b"\x15", b"\x0b"]:
    s.write(x); time.sleep(0.08); s.read(4096)
s.write(b"\r"); time.sleep(0.15); s.read(4096)
drain(2)

# ensure root
b = drain(1)
if b"shell@" in b:
    s.write(b"su\r"); time.sleep(1); drain(2)

s.reset_input_buffer()
s.write(cmd.encode() + b"\r")

t0 = time.time(); out = b""; last = t0
while time.time() - t0 < WAIT:
    d = s.read(8192)
    if d:
        out += d
        last = time.time()
    elif time.time() - last > 4 and len(out) > 100:
        break
    time.sleep(0.02)

text = out.decode("utf-8", "replace")
open(outfile, "w", encoding="utf-8").write(text)
print("LEN", len(text))
print("SAVED", outfile)
s.close()
