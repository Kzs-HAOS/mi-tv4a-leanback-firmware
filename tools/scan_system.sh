#!/bin/bash
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img

echo "=== APK dirs ==="
for d in /app /priv-app /app/miui /vendor/app; do
  echo "--- $d ---"
  debugfs -R "ls -l $d" "$IMG" 2>/dev/null | grep -iE 'apk|DIR' | head -60
done

echo "=== find home/launcher apks via rdump ==="
rm -rf /tmp/sysdump
mkdir -p /tmp/sysdump
debugfs -R "rdump / /tmp/sysdump" "$IMG" 2>/dev/null
find /tmp/sysdump -type f \( -iname '*home*.apk' -o -iname '*launch*.apk' -o -iname '*patch*.apk' -o -iname '*desktop*.apk' \) 2>/dev/null

echo "=== grep CATEGORY_HOME in all apks ==="
for apk in $(find /tmp/sysdump -name '*.apk' 2>/dev/null); do
  if strings "$apk" 2>/dev/null | grep -q 'android.intent.category.HOME'; then
    echo "HOME_LAUNCHER: $apk"
  fi
done
