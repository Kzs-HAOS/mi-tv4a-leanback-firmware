#!/bin/sh
# Patch init.rc in the unpacked ramdisk to fix SuperSU immutable lock.
# Run inside WSL from the ramdisk root dir (boot_tcp_check/rfs).
set -e

cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_tcp_check/rfs

# Backup original
cp init.rc init.rc.bak_supersu

# Remove the old ROOT FINAL block's su-copy lines (which overwrite SuperSU su with minisu)
# and replace with immutable-removal + supolicy fix.
python3 - <<'PYEOF'
import re
p='init.rc'
s=open(p,encoding='utf-8',errors='replace').read()

old = """# ==== ROOT FINAL: permissive + install setuid su ====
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
    setprop ro.root.status 2"""

new = """# ==== SUPERSU FIX: remove immutable, keep SuperSU su, permissive ====
on early-init
    write /sys/fs/selinux/enforce 0

on property:sys.boot_completed=1
    mount -o remount,rw /system
    /system/xbin/busybox chattr -i /system/xbin/su
    /system/xbin/busybox chattr -i /system/bin/su
    /system/xbin/busybox chattr -i /system/xbin/daemonsu
    mount -o remount,ro /system
    start adbd
    setprop ro.root.status 3"""

if old not in s:
    print('OLD BLOCK NOT FOUND - trying regex')
    # fallback: locate by markers
    idx = s.find('# ==== ROOT FINAL:')
    if idx < 0:
        raise SystemExit('ROOT FINAL marker not found at all')
    end = s.find('setprop ro.root.status 2', idx)
    if end < 0:
        raise SystemExit('end marker not found')
    end += len('setprop ro.root.status 2')
    s = s[:idx] + new + s[end:]
else:
    s = s.replace(old, new)

open(p,'w',encoding='utf-8').write(s)
print('init.rc patched OK')
PYEOF

# Fix permissions (critical: avoid 777 insecure ramdisk)
chmod 755 init
chmod 644 init.rc default.prop
chmod 4755 sbin/su
echo "=== permissions after patch ==="
stat -c '%a %n' init init.rc default.prop sbin/su

echo "=== patched block ==="
grep -n -A14 'SUPERSU FIX' init.rc
