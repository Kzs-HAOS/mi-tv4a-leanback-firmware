#!/bin/bash
# 修正版: 使用 PIE su (armv7/su), 设 4755, init 启动时自动替换 /system/xbin/su
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

W=/tmp/root_ramdisk2
SRC=boot_wifi_work/ramdisk.cpio.wifi
ABS=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work

echo "=== 1. 解包 ramdisk ==="
rm -rf "$W"; mkdir -p "$W"; cd "$W"
cpio -id --quiet < "/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/$SRC"
chmod -R u+w .

echo "=== 2. 注入 PIE su (armv7/su) + supolicy ==="
SU=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/su
SUPOLICY=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/supolicy
LIBSUPOL=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/libsupol.so
cp "$SU" sbin/su
cp "$SUPOLICY" sbin/supolicy
cp "$LIBSUPOL" sbin/libsupol.so
# su 必须 4755 setuid
chmod 4755 sbin/su
chmod 0755 sbin/supolicy
chmod 0644 sbin/libsupol.so

echo "=== 3. init.rc: SELinux permissive + 替换 system su + 启动 daemon ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
# 清除旧 ROOT 块
for m in ['# ==== ROOT: SELinux permissive','# ==== ROOT: patch live sepolicy']:
    if m in s:
        s=s[:s.index(m)]
block='''
# ==== ROOT v2: permissive + install PIE su into /system ====
on early-init
    write /sys/fs/selinux/enforce 0

on property:sys.boot_completed=1
    mount -o remount,rw /system
    copy /sbin/su /system/xbin/su
    chmod 4755 /system/xbin/su
    chown root root /system/xbin/su
    copy /sbin/su /system/bin/su
    chmod 4755 /system/bin/su
    chown root root /system/bin/su
    copy /sbin/supolicy /system/xbin/supolicy
    chmod 0755 /system/xbin/supolicy
    mount -o remount,ro /system
    export LD_LIBRARY_PATH /sbin
    exec u:r:init:s0 root root -- /system/xbin/su --daemon
    setprop ro.root.status 1
'''
s = s + block
open(p,'w').write(s)
print('init.rc len', len(s))
PY

echo "=== 4. 权限修正 ==="
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;
chmod 755 init sbin/adbd sbin/supolicy 2>/dev/null || true
chmod 4755 sbin/su 2>/dev/null || true
chmod 644 sbin/libsupol.so default.prop wpa_supplicant.conf WifiConfigStore.xml 2>/dev/null || true

echo "=== 5. 打包 ==="
find . | sort | cpio -o -H newc --quiet > "$ABS/ramdisk.cpio.root2"
gzip -n -c "$ABS/ramdisk.cpio.root2" > "$ABS/ramdisk.gz.root2"
mkdir -p "$ABS/root_work2"
cp "$ABS/header.bin" "$ABS/root_work2/header.bin"
cp "$ABS/kernel" "$ABS/root_work2/kernel"
cp "$ABS/second" "$ABS/root_work2/second"
cp "$ABS/ramdisk.gz.root2" "$ABS/root_work2/ramdisk.gz"
python3 - <<'PY'
import struct
p='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work/root_work2/header.bin'
h=bytearray(open(p,'rb').read())
cmd=b'androidboot.selinux=permissive androidboot.verifiedbootstate=orange'
h[64:64+len(cmd)]=cmd
open(p,'wb').write(h)
PY
echo "ramdisk.gz.root2: $(stat -c %s "$ABS/ramdisk.gz.root2")"
echo "=== DONE ==="
