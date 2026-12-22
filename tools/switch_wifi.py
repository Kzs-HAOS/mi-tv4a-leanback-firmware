import serial, time

PORT = "COM15"
s = serial.Serial(PORT, 115200, timeout=0.2, write_timeout=5)
P = [b"root@matrix:/ #", b"shell@matrix:/ $", b"shell@matrix:/ #"]

def hp(b):
    return any(p in b for p in P)

def drain(t=3):
    t0 = time.time(); b = b""
    while time.time() - t0 < t:
        d = s.read(4096)
        if d: b += d
        if hp(b): break
        time.sleep(0.03)
    return b

def run(c, t=6):
    for x in [b"\x07", b"\x03", b"\x15", b"\x0b"]:
        s.write(x); time.sleep(0.08); s.read(4096)
    s.write(b"\r"); time.sleep(0.12); drain(1)
    s.reset_input_buffer()
    s.write(c.encode() + b"\r")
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

drain()
b0 = drain(1)
if b"shell@" in b0:
    s.write(b"su\r"); time.sleep(1); drain(2)

steps = [
    ("disable wifi", "svc wifi disable", 5),
    ("sleep", "sleep 2", 3),
    ("edit store", "sed -i s#kzs1#kzs#g /data/misc/wifi/WifiConfigStore.xml", 3),
    ("edit supp", "sed -i s#kzs1#kzs#g /data/misc/wifi/wpa_supplicant.conf", 3),
    ("verify store", "grep -o kzs[0-9]* /data/misc/wifi/WifiConfigStore.xml", 4),
    ("verify supp", "grep -o kzs[0-9]* /data/misc/wifi/wpa_supplicant.conf", 4),
]
for name, c, t in steps:
    o = run(c, t)
    print("---", name, "---")
    print(o[:600])
s.close()
