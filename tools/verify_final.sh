#!/bin/bash
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
echo "===== FINAL VERIFICATION ====="
echo ""
echo "--- [1] build.prop ADB settings ---"
debugfs -R "cat /build.prop" "$IMG" 2>/dev/null | grep -E '^ro\.adb\.secure|^ro\.debuggable|^persist\.sys\.usb\.config|^service\.adb\.tcp\.port'
echo ""
echo "--- [2] Leanback installed ---"
debugfs -R "ls -l /priv-app/LeanbackLauncher" "$IMG" 2>/dev/null | grep -i apk
echo "Leanback label: $(debugfs -R 'ea_get /priv-app/LeanbackLauncher/LeanbackLauncher.apk security.selinux' "$IMG" 2>/dev/null | grep -o 'u:object_r:[^ ]*')"
echo ""
echo "--- [3] Stock launchers gone ---"
echo "TvHome dir:"; debugfs -R "ls -p /vendor/app/TvHome" "$IMG" 2>/dev/null | tr '/' '\n' | grep -i apk || echo "  (no apk - OK)"
echo "SmartHomeTV dir:"; debugfs -R "ls -p /vendor/app/SmartHomeTV" "$IMG" 2>/dev/null | tr '/' '\n' | grep -i apk || echo "  (no apk - OK)"
echo ""
echo "--- [4] Bloat removed (should be empty) ---"
for d in AdServer MiTVShop MiTVPay AppUpgrade MiTVStat DeviceReport; do
  cnt=$(debugfs -R "ls -p /vendor/app/$d" "$IMG" 2>/dev/null | tr '/' '\n' | grep -c '\.apk$' || true)
  echo "  $d: $cnt apks"
done
echo ""
echo "--- [5] HDMI software attempt ---"
debugfs -R "cat /etc/tvconfig.conf" "$IMG" 2>/dev/null | grep -i 'display.mode.type'
echo ""
echo "--- [6] Filesystem health ---"
e2fsck -fn "$IMG" 2>&1 | grep -E 'clean|errors|PASS|files' | tail -2
echo ""
echo "--- [7] Image sizes ---"
ls -lh images/boot.img images/system.img
echo ""
echo "--- [8] Removed APKs backup ---"
ls -1 images/removed_apks/*.apk 2>/dev/null | wc -l
