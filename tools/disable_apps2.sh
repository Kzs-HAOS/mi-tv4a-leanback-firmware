#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
BK=images/removed_apks
mkdir -p "$BK"

remove_apk() {
  local path="$1"
  # 从 debugfs ls 确认存在
  local name=$(basename "$path")
  local dir=$(dirname "$path")
  if ! debugfs -R "ls -l $dir" "$IMG" 2>/dev/null | grep -q "$name"; then
    echo "  skip (not found): $path"
    return
  fi
  # dump 备份到本地
  debugfs -R "dump $path $BK/$name" "$IMG" 2>/dev/null
  # 从镜像删除
  debugfs -w -R "rm $path" "$IMG" 2>/dev/null
  echo "  removed: $path (backup: $BK/$name)"
}

echo "=== Disable stock launchers ==="
remove_apk /vendor/app/TvHome/TvHome.apk
remove_apk /vendor/app/SmartHomeTV/SmartHomeTV.apk

echo "=== Disable bloat apps ==="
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
  remove_apk "$p"
done

echo "=== Verify launchers removed ==="
debugfs -R 'ls -l /vendor/app/TvHome' "$IMG" 2>/dev/null
debugfs -R 'ls -l /vendor/app/SmartHomeTV' "$IMG" 2>/dev/null
echo "=== backup count ==="
ls -1 "$BK" | wc -l
echo "=== fsck ==="
e2fsck -fn "$IMG" 2>&1 | tail -2
