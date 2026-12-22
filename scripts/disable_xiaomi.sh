#!/system/bin/sh
# 禁用小米生态 / 推广软件（可恢复：pm enable <pkg>）
PKGS="
com.duokan.airkan.tvbox
com.mi.miplay.mitvupnpsink
com.mipay.wallet.tv
com.mitv.alarmcenter
com.mitv.gallery
com.mitv.screensaver
com.mitv.videoplayer
com.miui.core
com.miui.systemAdSolution
com.tencent.android.qqdownloader
com.xiaomi.account
com.xiaomi.account.auth
com.xiaomi.gamecenter.sdk.service.mibox
com.xiaomi.mibox.lockscreen
com.xiaomi.miplay
com.xiaomi.mitv.appstore
com.xiaomi.mitv.handbook
com.xiaomi.mitv.karaoke.service
com.xiaomi.mitv.media
com.xiaomi.mitv.mediaexplorer
com.xiaomi.mitv.providers.settings
com.xiaomi.mitv.remotecontroller.service
com.xiaomi.mitv.settings
com.xiaomi.mitv.smartshare
com.xiaomi.mitv.systemui
com.xiaomi.mitv.tvmanager
com.xiaomi.mitv.tvplayer
com.xiaomi.mitv.tvpush.tvpushservice
com.xiaomi.mitv.upgrade
com.xiaomi.tv.gallery
com.xiaomi.upnp
com.xm.webcontent
mitv.service
"
OK=0; FAIL=0
for p in $PKGS; do
  R=$(pm disable-user "$p" 2>&1)
  case "$R" in
    *disabled*) OK=$((OK+1)) ;;
    *) FAIL=$((FAIL+1)); echo "SKIP $p : $R" ;;
  esac
done
echo "DISABLED=$OK SKIPPED=$FAIL"
echo "=== 剩余启用的小米/生态包 ==="
pm list packages -e | grep -iE "xiaomi|miui|mitv|miplay|mipay|duokan|qqdownloader|sogou|xm\.webcontent|^package:mitv" || echo NONE
