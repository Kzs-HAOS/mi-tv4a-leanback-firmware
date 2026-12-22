#!/bin/bash
# 生成最终 boot：稳定 TCP ADB + root + WiFi，移除 USB config 对 adbd 的干扰
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
BASE=$PWD
SRC=$BASE/boot_wifi_work/ramdisk.cpio.static
W=/tmp/wk_final
ABS=$BASE/boot_wifi_work

echo "=== 1. 解包 ==="
rm -rf "$W"; mkdir -p "$W"; cd "$W"
cpio -id --quiet < "$SRC"
chmod -R u+w .

echo "=== 2. 修改 init.usb.rc：移除 stop adbd（避免 USB gadget 失败时杀 adbd）==="
python3 - <<'PY'
p='init.usb.rc'
s=open(p).read()
# 把所有 stop adbd 改为注释，保留其余 gadget 动作
n=s.count('stop adbd')
s=s.replace('    stop adbd', '    # stop adbd  # DISABLED: keep adbd alive for TCP mode')
open(p,'w').write(s)
print('init.usb.rc: replaced', n, 'stop adbd')
PY

echo "=== 3. 修改 init.usb.configfs.rc：同样移除 stop adbd ==="
python3 - <<'PY'
p='init.usb.configfs.rc'
s=open(p).read()
n=s.count('stop adbd')
s=s.replace('    stop adbd', '    # stop adbd  # DISABLED: keep adbd alive for TCP mode')
open(p,'w').write(s)
print('init.usb.configfs.rc: replaced', n, 'stop adbd')
PY

echo "=== 4. 修改 init.rc：boot_completed 明确 start adbd，且设置 TCP 端口 ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
# 在 ROOT FINAL 块前插入新的 ADB TCP 稳定块
marker='# ==== ROOT FINAL'
if marker in s:
    idx=s.index(marker)
    block='''# ==== ADB TCP STABLE ====
on property:sys.boot_completed=1
    setprop service.adb.tcp.port 5555
    start adbd

'''
    s=s[:idx]+block+s[idx:]
open(p,'w').write(s)
print('init.rc added ADB TCP STABLE block')
PY

echo "=== 5. 确保 default.prop 有 TCP 端口 ==="
grep -q '^service.adb.tcp.port=5555' default.prop || echo 'service.adb.tcp.port=5555' >> default.prop
grep -n 'service.adb.tcp.port' default.prop

echo "=== 6. 权限修正（关键：先 chown 后 chmod，避免 setuid 丢失）==="
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;
chmod 755 init sbin/adbd 2>/dev/null || true
chmod 4755 sbin/su 2>/dev/null || true
chmod 644 default.prop wpa_supplicant.conf WifiConfigStore.xml 2>/dev/null || true

echo "=== 7. 打包 ==="
find . | sort | cpio -o -H newc --quiet > "$ABS/ramdisk.cpio.tcp"
gzip -n -c "$ABS/ramdisk.cpio.tcp" > "$ABS/ramdisk.gz.tcp"
mkdir -p "$ABS/tcp_work"
cp "$ABS/header.bin" "$ABS/tcp_work/header.bin"
cp "$ABS/kernel" "$ABS/tcp_work/kernel"
cp "$ABS/second" "$ABS/tcp_work/second"
cp "$ABS/ramdisk.gz.tcp" "$ABS/tcp_work/ramdisk.gz"
python3 "$BASE/tools/bootimg.py" repack "$ABS/tcp_work" "$BASE/images/boot.img.tcp"
echo "=== 8. info ==="
python3 "$BASE/tools/bootimg.py" info "$BASE/images/boot.img.tcp"
ls -l "$BASE/images/boot.img.tcp"
echo "=== DONE ==="
