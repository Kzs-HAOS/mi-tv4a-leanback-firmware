#!/bin/bash
# 集成 yuu.ink 文章的原生 Android 设置到 system.img
# Settings.apk -> /priv-app/Settings/ (platform 签名匹配, 完整 system 权限)
# Starter.apk  -> /app/Starter/ (桌面入口)
# 移除之前崩溃的 fugu TvSettings
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
SETTINGS=firmware/tvsettings/yuu136/Settings.apk
STARTER=firmware/tvsettings/yuu136/Starter.apk
LABEL='u:object_r:system_file:s0'

echo "=== 1. verify APKs ==="
ls -l "$SETTINGS" "$STARTER"

echo "=== 2. 写入原生 Settings.apk 到 /priv-app/Settings/ ==="
debugfs -w -R "write $SETTINGS /priv-app/Settings/Settings.apk" "$IMG" 2>/dev/null
debugfs -w -R "sif /priv-app/Settings mode 040755" "$IMG" 2>/dev/null
debugfs -w -R "sif /priv-app/Settings/Settings.apk mode 0100644" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /priv-app/Settings security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /priv-app/Settings/Settings.apk security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
echo "Settings written"

echo "=== 3. 写入 Starter.apk 到 /app/Starter/ ==="
debugfs -w -R "mkdir /app/Starter" "$IMG" 2>/dev/null || true
debugfs -w -R "write $STARTER /app/Starter/Starter.apk" "$IMG" 2>/dev/null
debugfs -w -R "sif /app/Starter mode 040755" "$IMG" 2>/dev/null
debugfs -w -R "sif /app/Starter/Starter.apk mode 0100644" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /app/Starter security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /app/Starter/Starter.apk security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
echo "Starter written"

echo "=== 4. 移除崩溃的 fugu TvSettings ==="
debugfs -w -R "rm /priv-app/TvSettings/TvSettings.apk" "$IMG" 2>/dev/null
debugfs -w -R "rmdir /priv-app/TvSettings" "$IMG" 2>/dev/null
echo "TvSettings removed"

echo "=== 5. verify ==="
echo "--- Settings dir ---"
debugfs -R "ls -l /priv-app/Settings" "$IMG" 2>/dev/null
echo "--- Starter dir ---"
debugfs -R "ls -l /app/Starter" "$IMG" 2>/dev/null
echo "--- sha compare Settings ---"
debugfs -R "dump /priv-app/Settings/Settings.apk /tmp/verify_settings.apk" "$IMG" 2>/dev/null
sha256sum "$SETTINGS" /tmp/verify_settings.apk
echo "--- xattr ---"
debugfs -R "ea_get /priv-app/Settings/Settings.apk security.selinux" "$IMG" 2>/dev/null

echo "=== 6. e2fsck ==="
e2fsck -fn "$IMG" 2>&1 | tail -5
echo "=== DONE ==="
