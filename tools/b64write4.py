import serial, time, sys, hashlib, os, re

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

def run(c, t=4):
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

def md5_from(out):
    m = re.search(r'([0-9a-f]{32})', out)
    return m.group(1) if m else None

b64 = open(sys.argv[1]).read().strip()
target = sys.argv[2]
expect_md5 = sys.argv[3] if len(sys.argv) > 3 else ""

drain(3); reset()
if b"shell@" in drain(2):
    s.write(b"su\r"); time.sleep(1); drain(2)

d = os.path.dirname(target); fn = os.path.basename(target)
run("cd " + d)
run("rm -f b64tmp c*")

CH = 48
chunks = [b64[i:i+CH] for i in range(0, len(b64), CH)]
want_all = hashlib.md5(b64.encode()).hexdigest()
print("chunks", len(chunks), "want_all", want_all)

# write each chunk file with md5 verify
for i, ch in enumerate(chunks):
    cf = "c%02d" % i
    want = hashlib.md5(ch.encode()).hexdigest()
    ok = False
    for attempt in range(15):
        run("rm -f " + cf, 2)
        run("echo -n %s > %s" % (ch, cf), 2)
        m = md5_from(run("md5sum " + cf, 2))
        if m == want:
            ok = True; break
    if not ok:
        print("FAIL chunk", i, "want", want, "got", m); s.close(); sys.exit(1)
print("all chunks written")

# merge: single cat with all filenames, retry until md5 matches
names = " ".join("c%02d" % i for i in range(len(chunks)))
merged_ok = False
for attempt in range(20):
    run("rm -f b64tmp", 2)
    run("cat %s > b64tmp" % names, 3)
    m = md5_from(run("md5sum b64tmp", 3))
    if m == want_all:
        merged_ok = True; break
    print("merge attempt", attempt, "got", m)
if not merged_ok:
    print("MERGE FAIL"); s.close(); sys.exit(1)
print("merged OK", want_all)

# decode + verify file md5
run("base64 -d < b64tmp > " + fn)
m = md5_from(run("md5sum " + fn, 4))
print("FILE MD5", m, "want", expect_md5, "MATCH", m == expect_md5)
run("chmod 660 " + fn)
run("chown wifi:wifi " + fn)
run("rm -f b64tmp c*")
s.close()
