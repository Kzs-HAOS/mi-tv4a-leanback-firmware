#!/bin/bash
# 用静态编译的 minisu 替换动态版本，避免 __stack_chk_guard 符号缺失
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

BASE=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
W=/tmp/root_static
SRC=$BASE/boot_wifi_work/ramdisk.cpio.wifi
ABS=$BASE/boot_wifi_work
MINISU=$BASE/firmware/root/minisu/minisu_static

echo "=== 1. 解包 ramdisk ==="
rm -rf "$W"; mkdir -p "$W"; cd "$W"
cpio -id --quiet < "$SRC"
chmod -R u+w .

echo "=== 2. 注入静态 minisu 为 /sbin/su (4755) ==="
cp "$MINISU" sbin/su
chmod 4755 sbin/su

echo "=== 3. init.rc: 复用 ROOT FINAL 块（permissive + 安装 su + start adbd）==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
for m in ['# ==== ROOT: SELinux permissive','# ==== ROOT v2','# ==== ROOT v3','# ==== ROOT FINAL']:
    if m in s: s=s[:s.index(m)]
s = s.replace('    setprop ctl.restart adbd', '    start adbd')
block='''
# ==== ROOT FINAL: permissive + install setuid su ====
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
    mount -o remount,ro /system
    start adbd
    setprop ro.root.status 2
'''
s = s + block
open(p,'w').write(s)
print('init.rc len', len(s))
PY

echo "=== 4. 权限修正 ==="
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;
chmod 755 init sbin/adbd 2>/dev/null || true
chmod 4755 sbin/su 2>/dev/null || true
chmod 644 default.prop wpa_supplicant.conf WifiConfigStore.xml 2>/dev/null || true

echo "=== 5. 打包 ==="
find . | sort | cpio -o -H newc --quiet > "$ABS/ramdisk.cpio.static"
gzip -n -c "$ABS/ramdisk.cpio.static" > "$ABS/ramdisk.gz.static"
mkdir -p "$ABS/static_work"
cp "$ABS/header.bin" "$ABS/static_work/header.bin"
cp "$ABS/kernel" "$ABS/static_work/kernel"
cp "$ABS/second" "$ABS/static_work/second"
cp "$ABS/ramdisk.gz.static" "$ABS/static_work/ramdisk.gz"
python3 - <<'PY'
p='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work/static_work/header.bin'
h=bytearray(open(p,'rb').read())
cmd=b'androidboot.selinux=permissive androidboot.verifiedbootstate=orange'
h[64:64+len(cmd)]=cmd
open(p,'wb').write(h)
PY
python3 /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/tools/bootimg.py repack "$ABS/static_work" "$BASE/images/boot.img.static"
echo "=== 6. info ==="
python3 /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/tools/bootimg.py info "$BASE/images/boot.img.static"
ls -l "$BASE/images/boot.img.static"
echo "=== DONE ==="
