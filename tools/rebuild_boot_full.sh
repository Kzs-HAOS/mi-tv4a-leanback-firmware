#!/bin/bash
set -e
SRC='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/ramdisk_root'
O='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_work'
PUBKEY='/mnt/c/Users/Km070/.android/adbkey.pub'
W=/tmp/ramdisk_fix

echo "=== 1. fresh copy to ext4 ==="
rm -rf "$W"
cp -a "$SRC" "$W"
cd "$W"

echo "=== 2. fix permissions ==="
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;
chmod 755 init sbin/adbd

echo "=== 3. clean old trigger, place pubkey ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
marker='# ==== ADB no-auth fix'
if marker in s:
    s=s[:s.index(marker)]
open(p,'w').write(s)
print('init.rc cleaned, len', len(s))
PY
cp "$PUBKEY" "$W/pc_adbkey.pub"
chmod 644 "$W/pc_adbkey.pub"
echo "pubkey bytes: $(stat -c %s "$W/pc_adbkey.pub")"

echo "=== 4. append init trigger ==="
cat >> init.rc <<'EOF'

# ==== ADB no-auth fix: seed PC pubkey, restart adbd after boot ====
on property:sys.boot_completed=1
    mkdir /data/misc/adb 0770 system shell
    copy /pc_adbkey.pub /data/misc/adb/adb_keys
    chown system shell /data/misc/adb/adb_keys
    chmod 660 /data/misc/adb/adb_keys
    restorecon /data/misc/adb/adb_keys
    setprop ctl.restart adbd
EOF
tail -10 init.rc

echo "=== 5. verify perms ==="
stat -c '%a %n' init.rc default.prop init sbin/adbd pc_adbkey.pub

echo "=== 6. build cpio + gzip ==="
find . | sort | cpio -o -H newc --quiet > "$O/ramdisk.cpio.new"
gzip -n -c "$O/ramdisk.cpio.new" > "$O/ramdisk.gz.new"
echo "gz size: $(stat -c %s "$O/ramdisk.gz.new")"

echo "=== 7. verify cpio contents ==="
cpio -itv < "$O/ramdisk.cpio.new" 2>/dev/null | grep -E 'default.prop|init.rc|pc_adbkey.pub| ./init$|sbin/adbd'
echo "=== DONE ==="
