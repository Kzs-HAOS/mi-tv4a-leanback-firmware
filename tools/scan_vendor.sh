#!/bin/bash
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
echo "=== /vendor/app 列表 ==="
debugfs -R "ls -l /vendor/app" "$IMG" 2>/dev/null
echo "=== TvHome manifest HOME category ==="
strings -el /tmp/sysdump/vendor/app/TvHome/TvHome.apk 2>/dev/null | grep -iE 'category.HOME|tvhome|patchwall|launcher' | head -10
echo "=== SmartHomeTV manifest ==="
strings -el /tmp/sysdump/vendor/app/SmartHomeTV/SmartHomeTV.apk 2>/dev/null | grep -iE 'category.HOME|tvhome|patchwall|launcher' | head -10
echo "=== 所有声明 HOME 的 apk (UTF-16) ==="
for apk in $(find /tmp/sysdump -name '*.apk' 2>/dev/null); do
  if strings -el "$apk" 2>/dev/null | grep -q 'android.intent.category.HOME'; then
    echo "HOME: $apk"
  fi
done
