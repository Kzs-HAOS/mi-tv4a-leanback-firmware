#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
APK=firmware/tvsettings/fugu-mmb29u/TvSettings.apk
LABEL='u:object_r:system_file:s0'
DIR='/priv-app/TvSettings'
DST="$DIR/TvSettings.apk"

echo "=== 1. verify APK ==="
ls -l "$APK"

echo "=== 2. create dir + write APK ==="
debugfs -w -R "mkdir $DIR" "$IMG" 2>/dev/null || true
debugfs -w -R "write $APK $DST" "$IMG" 2>/dev/null
echo "written"

echo "=== 3. set modes + SELinux labels ==="
debugfs -w -R "sif $DIR mode 040755" "$IMG" 2>/dev/null
debugfs -w -R "sif $DST mode 0100644" "$IMG" 2>/dev/null
debugfs -w -R "ea_set $DIR security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
debugfs -w -R "ea_set $DST security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
echo "labels set"

echo "=== 4. verify ==="
debugfs -R "ls -l $DIR" "$IMG" 2>/dev/null
echo "--- xattr ---"
debugfs -R "ea_get $DST security.selinux" "$IMG" 2>/dev/null
echo "--- dump & sha compare ---"
debugfs -R "dump $DST /tmp/TvSettings_verify.apk" "$IMG" 2>/dev/null
sha256sum "$APK" /tmp/TvSettings_verify.apk

echo "=== 5. e2fsck ==="
e2fsck -fn "$IMG" 2>&1 | tail -3
echo "=== DONE ==="
