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
    for x in [b"\x07", b"\x03", b"\x07", b"\x15", b"\x01", b"\x0b"]:
        s.write(x); time.sleep(0.05); s.read(4096)
    s.write(b"\r"); time.sleep(0.1); s.read(4096)

def slow_send(c):
    for ch in c.encode():
        s.write(bytes([ch])); time.sleep(0.003)
    s.write(b"\r")

def run_once(c, t=5):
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
            time.sleep(0.1); d2 = s.read(4096)
            if d2: b += d2; continue
            break
        time.sleep(0.03)
    return b.decode("utf-8", "replace")

def run(c, t=5, tries=6):
    # clean echo of command: find first echo line containing the command token
    for i in range(tries):
        out = run_once(c, t)
        # strip control chars for matching
        clean = "".join(ch for ch in out if ch.isprintable() or ch == "\n")
        if c in clean:
            return out, True, i
    return out, False, tries

drain(3)
reset()
b0 = drain(2)
if b"shell@" in b0:
    s.write(b"su\r"); time.sleep(1); drain(2)

args = sys.argv[1:]
for c in args:
    out, ok, tries = run(c, 6)
    tag = "OK" if ok else "POLLUTED"
    print("--- [%s x%d] %s ---" % (tag, tries, c))
    # print output after the echoed command
    clean = out.replace("\r", "")
    idx = clean.find(c)
    body = clean[idx+len(c):] if idx >= 0 else clean
    print(body[:800].strip())
s.close()
