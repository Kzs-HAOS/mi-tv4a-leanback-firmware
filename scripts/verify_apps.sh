#!/system/bin/sh
# 逐个启动 app 并报告前台 activity，验证能否打开
for p in com.grarak.kerneladiutor com.amaze.filemanager org.adaway com.zzzmode.appopsx com.termoneplus bin.mt.plus; do
  echo "=== $p ==="
  monkey -p "$p" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 4
  dumpsys activity activities 2>/dev/null | grep -m1 'mResumedActivity'
done
