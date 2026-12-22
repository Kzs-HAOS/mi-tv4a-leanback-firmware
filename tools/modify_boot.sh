#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

echo "=== 1. Modify default.prop ==="
F=ramdisk_root/default.prop
# 移除已存在的目标键（避免重复），再追加统一配置
sed -i \
  -e '/^ro\.secure=/d' \
  -e '/^ro\.debuggable=/d' \
  -e '/^ro\.adb\.secure=/d' \
  -e '/^persist\.service\.adb\.enable=/d' \
  -e '/^persist\.sys\.usb\.config=/d' \
  -e '/^service\.adb\.tcp\.port=/d' \
  "$F"
cat >> "$F" <<'EOF'

# ===== ADB / shell overrides (added by mod) =====
ro.secure=0
ro.debuggable=1
ro.adb.secure=0
persist.service.adb.enable=1
persist.sys.usb.config=adb
service.adb.tcp.port=5555
EOF
echo "--- modified default.prop tail ---"
tail -12 "$F"

echo "=== 2. Repack ramdisk.cpio ==="
cd ramdisk_root
find . | sort | cpio -o -H newc > ../boot_work/ramdisk.cpio.new 2>/dev/null
cd ..
mv boot_work/ramdisk.cpio.new boot_work/ramdisk.cpio
gzip -n -c boot_work/ramdisk.cpio > boot_work/ramdisk.gz
echo "ramdisk.gz size: $(stat -c %s boot_work/ramdisk.gz)"

echo "=== 3. Repack boot.img ==="
python tools/bootimg.py repack boot_work images/boot.img.new
mv images/boot.img.new images/boot.img
echo "=== DONE ==="
python tools/bootimg.py info images/boot.img | grep -E 'kernel_size|ramdisk_size|page_size'
