#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
APK=firmware/LeanbackOnFire_v1.63-release.apk
LABEL='u:object_r:system_file:s0'

echo "=== 1. Backup build.prop content, modify on host ==="
debugfs -R "cat /build.prop" "$IMG" 2>/dev/null > /tmp/build.prop.new
sed -i \
  -e '/^ro\.adb\.secure=/d' \
  -e '/^ro\.debuggable=/d' \
  -e '/^persist\.sys\.usb\.config=/d' \
  -e '/^service\.adb\.tcp\.port=/d' \
  /tmp/build.prop.new
cat >> /tmp/build.prop.new <<'EOF'

# ===== ADB / shell / launcher overrides (added by mod) =====
ro.adb.secure=0
ro.debuggable=1
persist.sys.usb.config=adb
service.adb.tcp.port=5555
EOF
echo "build.prop modified ($(wc -l < /tmp/build.prop.new) lines)"

echo "=== 2. Write build.prop back with correct label ==="
debugfs -w -R "rm /build.prop" "$IMG" 2>/dev/null
debugfs -w -R "write /tmp/build.prop.new /build.prop" "$IMG" 2>/dev/null
debugfs -w -R "sif /build.prop mode 0100644" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /build.prop security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
echo "build.prop written"

echo "=== 3. Install Leanback APK into /priv-app/LeanbackLauncher ==="
debugfs -w -R "mkdir /priv-app/LeanbackLauncher" "$IMG" 2>/dev/null || true
debugfs -w -R "write $APK /priv-app/LeanbackLauncher/LeanbackLauncher.apk" "$IMG" 2>/dev/null
debugfs -w -R "sif /priv-app/LeanbackLauncher mode 040755" "$IMG" 2>/dev/null
debugfs -w -R "sif /priv-app/LeanbackLauncher/LeanbackLauncher.apk mode 0100644" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /priv-app/LeanbackLauncher security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /priv-app/LeanbackLauncher/LeanbackLauncher.apk security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
echo "Leanback installed"

echo "=== 4. Disable stock launchers (rename .apk -> .apk.bak, reversible) ==="
for p in \
  "/vendor/app/TvHome/TvHome.apk" \
  "/vendor/app/SmartHomeTV/SmartHomeTV.apk"; do
  if debugfs -R "stat $p" "$IMG" 2>/dev/null | grep -q 'Inode'; then
    debugfs -w -R "mv $p ${p}.bak" "$IMG" 2>/dev/null && echo "  disabled: $p"
  fi
done

echo "=== 5. Slim down bloat (disable apks, reversible) ==="
for item in \
  /vendor/app/AdServer \
  /vendor/app/AppUpgrade \
  /vendor/app/MiTVAppStore \
  /vendor/app/MiTVShop \
  /vendor/app/MiTVPay \
  /vendor/app/MiTVPayment \
  /vendor/app/MiTvGameCenter \
  /vendor/app/MiGameCenterSDKService \
  /vendor/app/MiTVStat \
  /vendor/app/DeviceReport \
  /vendor/app/TVPushService \
  /vendor/app/jiajia-jianshenfang_T6 \
  /vendor/app/umi-droid \
  /vendor/app/umi-frontend \
  /app/MiuiDaemon \
  /app/MiTVBiAnalytics \
  /app/TVCalendar \
  /app/TVMusic \
  /app/TVScreenRecorder \
  /app/TWeather \
  /app/VoiceControl; do
  for apk in $(debugfs -R "ls -p $item" "$IMG" 2>/dev/null | tr '/' '\n' | grep '\.apk$'); do
    full="$item/$apk"
    debugfs -w -R "mv $full ${full}.bak" "$IMG" 2>/dev/null && echo "  disabled: $full"
  done
done

echo "=== 6. fsck verify ==="
e2fsck -fn "$IMG" 2>&1 | tail -3
echo "=== ALL DONE ==="
