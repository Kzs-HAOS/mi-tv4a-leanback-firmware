import serial, time, subprocess, sys

ADB = r"C:/Users/Km070/WorkBuddy/2026-12-19-15-55-07/tools/scrcpy/scrcpy-win64-v1.25/adb.exe"
D = "10.0.0.103:5555"
s = serial.Serial("COM15", 115200, timeout=0.2, write_timeout=5)

def drain(t=2):
    b=b""; t0=time.time()
    while time.time()-t0<t:
        d=s.read(4096)
        if d: b+=d
        time.sleep(0.03)
    return b.decode("utf-8","replace")

def send(c):
    for ch in c.encode(): s.write(bytes([ch])); time.sleep(0.003)
    s.write(b"\r")

def adb_tap(x,y):
    subprocess.run([ADB,"-s",D,"shell","input","tap",str(x),str(y)],capture_output=True,timeout=15)

def is_root(b):
    return "root@matrix" in b

# reset to shell
for x in [b"\x03",b"\x07",b"\x15",b"\x01"]:
    s.write(x); time.sleep(0.05); s.read(4096)
s.write(b"\r"); time.sleep(0.2); drain(1)

# 触发 su
send("/system/xbin/su")
time.sleep(2)
# 点授权（如果需要）
adb_tap(1160,742)
time.sleep(3)
b = drain(1)
print("=== su 状态 ===", "ROOT" if is_root(b) else "NOT ROOT")

if not is_root(b):
    # 再点一次
    adb_tap(1160,742); time.sleep(2); drain(1)
    send("id"); b=drain(2)
    print("=== retry ===", "ROOT" if is_root(b) else "NOT ROOT", b[-200:])

cmds = sys.argv[1:]
for c in cmds:
    send(c)
    out = drain(3)
    idx = out.rfind(c)
    body = out[idx+len(c):] if idx>=0 else out
    print("--- %s ---" % c)
    print(body.strip()[:600])
s.close()
