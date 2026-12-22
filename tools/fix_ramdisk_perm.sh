#!/bin/bash
set -e
SRC='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/ramdisk_root'
WORK='/tmp/ramdisk_fix'
OUT='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_work'

echo "=== 1. Copy ramdisk to native ext4 ==="
rm -rf "$WORK"
cp -a "$SRC" "$WORK"

echo "=== 2. Fix permissions ==="
# all dirs 755
find "$WORK" -type d -exec chmod 755 {} \;
# all files 644 first
find "$WORK" -type f -exec chmod 644 {} \;
# executables: init, adbd, and shell scripts
chmod 755 "$WORK/init"
chmod 755 "$WORK/sbin/adbd"
# sbin symlinks ok (ueventd/watchdogd -> init)
echo "--- key perms ---"
stat -c '%a %n' "$WORK/default.prop" "$WORK/init.rc" "$WORK/init" "$WORK/sbin/adbd"
echo "non-644 files (should be only exec/symlinks):"
find "$WORK" -type f ! -perm 644 -exec stat -c '%a %n' {} \;

echo "=== 3. Verify default.prop content ==="
tail -8 "$WORK/default.prop"

echo "=== 4. Build cpio with correct perms ==="
cd "$WORK"
find . | sort | cpio -o -H newc --quiet > "$OUT/ramdisk.cpio.new"
gzip -n -c "$OUT/ramdisk.cpio.new" > "$OUT/ramdisk.gz.new"
echo "ramdisk.gz.new size: $(stat -c %s "$OUT/ramdisk.gz.new")"

echo "=== 5. Verify cpio header modes ==="
cpio -itv < "$OUT/ramdisk.cpio.new" 2>/dev/null | grep -E 'default.prop|init.rc| ./init$|sbin/adbd' | head -10
echo "=== DONE ==="
