#!/bin/bash
# FINAL: 用自编译 minisu (无 daemon, setuid 提权) 替代 SuperSU su
# Permissive SELinux 下直接 setuid(0) 即可 root
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

W=/tmp/root_final
SRC=boot_wifi_work/ramdisk.cpio.wifi
ABS=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work
MINISU=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/minisu/minisu_android

echo "=== 1. 解包 ramdisk ==="
rm -rf "$W"; mkdir -p "$W"; cd "$W"
cpio -id --quiet < "/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/$SRC"
chmod -R u+w .

echo "=== 2. 注入 minisu 为 /sbin/su (4755) ==="
cp "$MINISU" sbin/su
chmod 4755 sbin/su
# 保留 supolicy 备用
SUPOLICY=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/supolicy
[ -f "$SUPOLICY" ] && cp "$SUPOLICY" sbin/supolicy && chmod 0755 sbin/supolicy

echo "=== 3. init.rc: permissive + 安装 minisu 到 system ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
for m in ['# ==== ROOT: SELinux permissive','# ==== ROOT v2','# ==== ROOT v3','# ==== ROOT FINAL']:
    if m in s: s=s[:s.index(m)]

# 移除旧的 ctl.restart adbd (对未运行 service 无效且可能导致 adbd 消失)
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
chmod 755 init sbin/adbd sbin/supolicy 2>/dev/null || true
chmod 4755 sbin/su 2>/dev/null || true
chmod 644 default.prop wpa_supplicant.conf WifiConfigStore.xml 2>/dev/null || true

echo "=== 5. 打包 ==="
find . | sort | cpio -o -H newc --quiet > "$ABS/ramdisk.cpio.final"
gzip -n -c "$ABS/ramdisk.cpio.final" > "$ABS/ramdisk.gz.final"
mkdir -p "$ABS/final_work"
cp "$ABS/header.bin" "$ABS/final_work/header.bin"
cp "$ABS/kernel" "$ABS/final_work/kernel"
cp "$ABS/second" "$ABS/final_work/second"
cp "$ABS/ramdisk.gz.final" "$ABS/final_work/ramdisk.gz"
python3 - <<'PY'
p='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work/final_work/header.bin'
h=bytearray(open(p,'rb').read())
cmd=b'androidboot.selinux=permissive androidboot.verifiedbootstate=orange'
h[64:64+len(cmd)]=cmd
open(p,'wb').write(h)
PY
echo "ramdisk.gz.final: $(stat -c %s "$ABS/ramdisk.gz.final")"
echo "=== DONE ==="
