import serial, time, sys

PORT = "COM15"
s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=5)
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
    # BEL, Ctrl+C, Ctrl+U(kill line), Ctrl+A, Ctrl+K -> clear line & any search
    for x in [b"\x07", b"\x03", b"\x07", b"\x15", b"\x01", b"\x0b"]:
        s.write(x); time.sleep(0.06); s.read(4096)
    s.write(b"\r"); time.sleep(0.12); s.read(4096)

def slow_send(c):
    for ch in c.encode():
        s.write(bytes([ch])); time.sleep(0.004)
    s.write(b"\r")

def run(c, t=5):
    reset()
    slow_send(c)
    t0 = time.time(); b = b""; seen = False
    while time.time() - t0 < t:
        d = s.read(4096)
        if d:
            b += d
            if hp(b): seen = True
        elif seen:
            time.sleep(0.12); d2 = s.read(4096)
            if d2: b += d2; continue
            break
        time.sleep(0.03)
    return b.decode("utf-8", "replace")

# init: drain, ensure root, disable emacs line editing
drain(3)
reset()
b0 = drain(2)
if b"shell@" in b0:
    s.write(b"su\r"); time.sleep(1); drain(2)
run("set +o emacs", 3)
run("set +o vi", 3)

for c in sys.argv[1:]:
    print("---", c, "---")
    print(run(c, 6)[:800])
s.close()
