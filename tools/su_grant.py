import serial, time, subprocess

ADB = r"C:/Users/Km070/WorkBuddy/2026-12-19-15-55-07/tools/scrcpy/scrcpy-win64-v1.25/adb.exe"
D = "10.0.0.103:5555"
s = serial.Serial("COM15", 115200, timeout=0.2, write_timeout=5)

def drain(t=2):
    b=b""; t0=time.time()
    while time.time()-t0<t:
        d=s.read(4096)
        if d: b+=d
        time.sleep(0.03)
    return b

def send(c):
    for ch in c.encode(): s.write(bytes([ch])); time.sleep(0.004)
    s.write(b"\r")

def adb(args, t=20):
    try:
        return subprocess.run([ADB,"-s",D,"shell"]+args, capture_output=True, text=True, timeout=t).stdout
    except Exception as e:
        return str(e)

# reset shell
for x in [b"\x03",b"\x07",b"\x15",b"\x01"]:
    s.write(x); time.sleep(0.05); s.read(4096)
s.write(b"\r"); time.sleep(0.2); drain(1)

print("=== 触发 su ===")
send("/system/xbin/su")
time.sleep(2)

# 点授权（可能弹框）
print("=== 点授权 ===")
print(adb(["input","tap","1160","742"]))
time.sleep(3)

print("=== 检查是否在 root shell ===")
send("id; echo SHELL_MARKER")
print(drain(3).decode("utf-8","replace"))

print("=== 执行 whoami ===")
send("whoami")
print(drain(2).decode("utf-8","replace"))
s.close()
