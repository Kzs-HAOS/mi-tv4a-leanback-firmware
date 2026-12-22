#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img

echo "=== Disable stock launchers ==="
for p in \
  "/vendor/app/TvHome/TvHome.apk" \
  "/vendor/app/SmartHomeTV/SmartHomeTV.apk"; do
  debugfs -w -R "mv $p ${p}.bak" "$IMG" 2>/dev/null && echo "  disabled: $p"
done

echo "=== Disable bloat apps ==="
# 逐个已知 apk（从之前扫描结果）
for p in \
  /vendor/app/AdServer/AdServer.apk \
  /vendor/app/AppUpgrade/AppUpgrade.apk \
  /vendor/app/MiTVAppStore/MiTVAppStore.apk \
  /vendor/app/MiTVShop/MiTVShop.apk \
  /vendor/app/MiTVPay/MiTVPay.apk \
  /vendor/app/MiTVPayment/MiTVPayment.apk \
  /vendor/app/MiTvGameCenter/MiTvGameCenter.apk \
  /vendor/app/MiGameCenterSDKService/MiGameCenterSDKService.apk \
  /vendor/app/MiTVStat/MiTVStat.apk \
  /vendor/app/DeviceReport/DeviceReport.apk \
  /vendor/app/TVPushService/TVPushService.apk \
  /vendor/app/jiajia-jianshenfang_T6/jiajia-jianshenfang_T6.apk \
  /vendor/app/umi-droid/umi-droid.apk \
  /vendor/app/umi-frontend/umi-frontend.apk \
  /app/MiuiDaemon/MiuiDaemon.apk \
  /app/MiTVBiAnalytics/MiTVBiAnalytics.apk \
  /app/TVCalendar/TVCalendar.apk \
  /app/TVMusic/TVMusic.apk \
  /app/TVScreenRecorder/TVScreenRecorder.apk \
  /app/TWeather/TWeather.apk \
  /app/VoiceControl/VoiceControl.apk; do
  if debugfs -w -R "mv $p ${p}.bak" "$IMG" 2>/dev/null; then echo "  disabled: $p"; fi
done

echo "=== Verify launchers ==="
debugfs -R 'ls -l /vendor/app/TvHome' "$IMG" 2>/dev/null
debugfs -R 'ls -l /vendor/app/SmartHomeTV' "$IMG" 2>/dev/null
echo "=== fsck ==="
e2fsck -fn "$IMG" 2>&1 | tail -2
