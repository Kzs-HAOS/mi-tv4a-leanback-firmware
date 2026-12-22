import serial, time, sys, hashlib

PORT = "COM15"
s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=10)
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

b64 = open(sys.argv[1]).read().strip()          # local base64 string
target = sys.argv[2]                             # remote target file
expect_md5 = sys.argv[3] if len(sys.argv) > 3 else ""

drain(3)
reset()
if b"shell@" in drain(2):
    s.write(b"su\r"); time.sleep(1); drain(2)

# cd to target dir, use short names
import os
d = os.path.dirname(target)
fn = os.path.basename(target)
tmp = "b64tmp"
run("cd " + d)
run("rm -f " + tmp)

CH = 48
chunks = [b64[i:i+CH] for i in range(0, len(b64), CH)]
print("chunks", len(chunks))
for i, ch in enumerate(chunks):
    # append chunk (no newline); base64 -d tolerates newlines but not needed
    ok = False
    for attempt in range(8):
        out = run("echo -n %s >> %s" % (ch, tmp), 3)
        # verify by reading back last chunk count via wc -c
        wc = run("wc -c < " + tmp, 3)
        m = None
        for line in wc.splitlines():
            line = line.strip()
            if line.isdigit():
                m = int(line)
        expect = (i+1)*CH
        if m == expect:
            ok = True
            break
    if not ok:
        print("FAIL chunk", i, "got", wc[:200])
        s.close()
        sys.exit(1)
    print("chunk", i, "ok", expect)

# decode
run("base64 -d < " + tmp + " > " + fn)
md5out = run("md5sum " + fn, 4)
print("MD5OUT:", md5out.strip()[:200])
if expect_md5:
    print("MATCH:", expect_md5 in md5out)
run("chmod 660 " + fn)
run("chown wifi:wifi " + fn)
run("rm -f " + tmp)
s.close()
