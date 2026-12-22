#!/bin/bash
# Build boot.img with SuperSU immutable fix.
# Works entirely inside WSL ext4 to preserve Unix permissions.
set -e

WIN_BASE="/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07"
WORK="/tmp/boot_supersu_work"

rm -rf "$WORK"
mkdir -p "$WORK/rfs"

# Extract fresh ramdisk from ORIGINAL cpio into ext4 (clean source)
cd "$WORK/rfs"
cpio -idmu --quiet < "$WIN_BASE/boot_tcp_check/ramdisk.cpio"

# Backup and patch init.rc
cp init.rc init.rc.bak_supersu

python3 - <<'PYEOF'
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

if old in s:
    s = s.replace(old, new)
    print('init.rc patched (exact match)')
else:
    idx = s.find('# ==== ROOT FINAL:')
    end = s.find('setprop ro.root.status 2', idx)
    if idx < 0 or end < 0:
        raise SystemExit('ROOT FINAL markers not found')
    end += len('setprop ro.root.status 2')
    s = s[:idx] + new + s[end:]
    print('init.rc patched (regex fallback)')

open(p,'w',encoding='utf-8').write(s)
PYEOF

# CRITICAL: set correct permissions in ext4
chmod 755 init
chmod 644 init.rc default.prop
chmod 4755 sbin/su
echo "=== permissions ==="
stat -c '%a %n' init init.rc default.prop sbin/su

# Repack cpio (newc format), deterministic order
find . -mindepth 1 -print0 | cpio -o -H newc -0 --quiet > "$WORK/newramdisk.cpio"

# gzip -9
gzip -9 -c "$WORK/newramdisk.cpio" > "$WORK/newramdisk.gz"

echo "=== sizes ==="
ls -l "$WORK/newramdisk.cpio" "$WORK/newramdisk.gz"

# Copy back to Windows
cp "$WORK/newramdisk.gz" "$WIN_BASE/boot_tcp_check/ramdisk_supersu.gz"
cp "$WORK/rfs/init.rc" "$WIN_BASE/boot_tcp_check/init_supersu.rc"
echo "DONE"
