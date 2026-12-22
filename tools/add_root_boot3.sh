#!/bin/bash
# v3: service 方式启动 daemonsu (从 /sbin/su PIE), 确保 root 可用
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

W=/tmp/root_ramdisk3
SRC=boot_wifi_work/ramdisk.cpio.wifi
ABS=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work

echo "=== 1. 解包 ramdisk ==="
rm -rf "$W"; mkdir -p "$W"; cd "$W"
cpio -id --quiet < "/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/$SRC"
chmod -R u+w .

echo "=== 2. 注入 PIE su (armv7/su) 4755 + supolicy ==="
SU=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/su
SUPOLICY=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/supolicy
LIBSUPOL=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/armv7/libsupol.so
cp "$SU" sbin/su; cp "$SUPOLICY" sbin/supolicy; cp "$LIBSUPOL" sbin/libsupol.so
chmod 4755 sbin/su; chmod 0755 sbin/supolicy; chmod 0644 sbin/libsupol.so

echo "=== 3. init.rc: permissive + service daemonsu + property trigger ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
for m in ['# ==== ROOT: SELinux permissive','# ==== ROOT v2','# ==== ROOT v3']:
    if m in s: s=s[:s.index(m)]

block='''
# ==== ROOT v3: permissive + daemonsu service ====
on early-init
    write /sys/fs/selinux/enforce 0

# daemonsu service: launched as root via init, PIE su from /sbin
service daemonsu /sbin/su --daemon
    class late_start
    user root
    group root
    seclabel u:r:init:s0
    oneshot
    disabled

on property:sys.boot_completed=1
    start daemonsu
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
find . | sort | cpio -o -H newc --quiet > "$ABS/ramdisk.cpio.root3"
gzip -n -c "$ABS/ramdisk.cpio.root3" > "$ABS/ramdisk.gz.root3"
mkdir -p "$ABS/root_work3"
cp "$ABS/header.bin" "$ABS/root_work3/header.bin"
cp "$ABS/kernel" "$ABS/root_work3/kernel"
cp "$ABS/second" "$ABS/root_work3/second"
cp "$ABS/ramdisk.gz.root3" "$ABS/root_work3/ramdisk.gz"
python3 - <<'PY'
p='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work/root_work3/header.bin'
h=bytearray(open(p,'rb').read())
cmd=b'androidboot.selinux=permissive androidboot.verifiedbootstate=orange'
h[64:64+len(cmd)]=cmd
open(p,'wb').write(h)
PY
echo "ramdisk.gz.root3: $(stat -c %s "$ABS/ramdisk.gz.root3")"
echo "=== DONE ==="
