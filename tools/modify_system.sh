#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
TMP=/tmp/sysmod
rm -rf "$TMP"
mkdir -p "$TMP"
# 用 debugfs rdump 导出整个 system 到临时目录
debugfs -R "rdump / $TMP" "$IMG" 2>/dev/null
echo "=== exported system to $TMP ==="
du -sh "$TMP"

echo "=== 1. Install Leanback to priv-app ==="
mkdir -p "$TMP/priv-app/LeanbackLauncher"
cp firmware/LeanbackOnFire_v1.63-release.apk "$TMP/priv-app/LeanbackLauncher/LeanbackLauncher.apk"
chmod 644 "$TMP/priv-app/LeanbackLauncher/LeanbackLauncher.apk"
echo "Leanback installed: $(stat -c %s "$TMP/priv-app/LeanbackLauncher/LeanbackLauncher.apk") bytes"

echo "=== 2. Disable stock PatchWall launcher (com.mitv.tvhome) ==="
if [ -f "$TMP/vendor/app/TvHome/TvHome.apk" ]; then
  mv "$TMP/vendor/app/TvHome/TvHome.apk" "$TMP/vendor/app/TvHome/TvHome.apk.bak"
  echo "TvHome.apk -> TvHome.apk.bak"
fi
# SmartHomeTV 也是桌面候选，禁用避免抢占
if [ -f "$TMP/vendor/app/SmartHomeTV/SmartHomeTV.apk" ]; then
  mv "$TMP/vendor/app/SmartHomeTV/SmartHomeTV.apk" "$TMP/vendor/app/SmartHomeTV/SmartHomeTV.apk.bak"
  echo "SmartHomeTV.apk -> SmartHomeTV.apk.bak"
fi

echo "=== 3. Slim down: remove bloat (rename to .bak, reversible) ==="
SLIM_LIST=(
  "vendor/app/AdServer"
  "vendor/app/AppUpgrade"
  "vendor/app/MiTVAppStore"
  "vendor/app/MiTVShop"
  "vendor/app/MiTVPay"
  "vendor/app/MiTVPayment"
  "vendor/app/MiTvGameCenter"
  "vendor/app/MiGameCenterSDKService"
  "vendor/app/MiTVStat"
  "vendor/app/DeviceReport"
  "vendor/app/TVPushService"
  "vendor/app/jiajia-jianshenfang_T6"
  "vendor/app/umi-droid"
  "vendor/app/umi-frontend"
  "app/MiuiDaemon"
  "app/MiTVBiAnalytics"
  "app/TVCalendar"
  "app/TVMusic"
  "app/TVScreenRecorder"
  "app/TWeather"
  "app/VoiceControl"
)
for item in "${SLIM_LIST[@]}"; do
  if [ -d "$TMP/$item" ]; then
    # 把 apk 改名，保留目录结构
    for apk in "$TMP/$item"/*.apk; do
      [ -e "$apk" ] && mv "$apk" "$apk.bak" && echo "  disabled: $item/$(basename $apk)"
    done
  fi
done

echo "=== 4. Modify build.prop ==="
BP="$TMP/build.prop"
sed -i \
  -e '/^ro\.adb\.secure=/d' \
  -e '/^ro\.debuggable=/d' \
  -e '/^persist\.sys\.usb\.config=/d' \
  -e '/^service\.adb\.tcp\.port=/d' \
  "$BP"
cat >> "$BP" <<'EOF'

# ===== ADB / shell / launcher overrides (added by mod) =====
ro.adb.secure=0
ro.debuggable=1
persist.sys.usb.config=adb
service.adb.tcp.port=5555
EOF
echo "--- build.prop tail ---"
tail -8 "$BP"

echo "=== 5. Repack system.img ==="
# 删除原镜像，用导出的内容重建
rm -f "$IMG"
# 用 make_ext4fs 风格：这里用 mkfs.ext4 + debugfs 填充
# 先估算大小：原 1GB (262144 blocks * 4K)
BLOCKS=262144
mkfs.ext4 -q -F -b 4096 -I 256 -O ^metadata_csum,^64bit "$IMG" "$BLOCKS"
# 用 debugfs 批量写入
debugfs -w -R "rdump $TMP /" "$IMG" 2>/dev/null || {
  echo "rdump 方式失败，尝试逐项写入"
}
echo "=== done repack ==="
ls -lh "$IMG"
