#!/bin/bash
# Build a permission-correct ramdisk.gz in WSL ext4 with:
#   - init.final.rc (full SuperSU fix + daemonsu service)
#   - /sbin/su owned by root:root mode 4755 (restore minisu fallback)
set -e
BASE=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
WORK=/tmp/ramdisk_final_work

rm -rf "$WORK"
mkdir -p "$WORK/rfs"
cd "$WORK/rfs"

# Extract original cpio (correct perms preserved in cpio)
cpio -idmu --quiet < "$BASE/boot_tcp_check/ramdisk.cpio"

# Replace init.rc with final patched version
cp "$BASE/init.final.rc" init.rc

# Fix ownership/permissions (critical)
chown root:root sbin/su
chmod 4755 sbin/su
chmod 755 init
chmod 644 init.rc default.prop

echo "=== critical perms ==="
stat -c '%a %U:%G %n' init init.rc default.prop sbin/su

echo "=== patch checks ==="
grep -c 'service daemonsu' init.rc
grep -c 'chattr -i' init.rc

# Repack
find . | cpio -o -H newc --quiet | gzip -9 > "$WORK/ramdisk.final.gz"
cp "$WORK/ramdisk.final.gz" "$BASE/images/ramdisk.final.gz"

echo "=== output ==="
ls -l "$BASE/images/ramdisk.final.gz"
gzip -t "$BASE/images/ramdisk.final.gz" && echo GZIP_OK
