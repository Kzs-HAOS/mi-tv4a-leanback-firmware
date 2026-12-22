#!/bin/bash
# All-in-one deployment: wait for ADB link, then do everything in one window.
cd "C:/Users/Km070/WorkBuddy/2026-12-19-15-55-07"
A="tools/scrcpy/scrcpy-win64-v1.25/adb.exe"
S="10.0.0.1:5555"
export MSYS2_ARG_CONV_EXCL='*'
for i in $(seq 1 150); do
  $A connect $S >/dev/null 2>&1
  $A -s $S shell "echo LINKUP" 2>/dev/null | grep -q LINKUP
  if [ $? -eq 0 ]; then
    echo "=== LINK UP at try $i ==="
    # push to /data first (fast, writable)
    $A -s $S push tools/netwatch_final.sh /data/local/tmp/nwf.sh 2>&1 | tail -1
    $A -s $S push tools/ir_final.sh /data/local/tmp/irf.sh 2>&1 | tail -1
    $A -s $S push firmware/tvsettings/yuu136/Starter.apk /data/local/tmp/Starter.apk 2>&1 | tail -1
    # install everything as root in one shell call
    $A -s $S shell "su -c 'mount -o remount,rw /system; cp /data/local/tmp/nwf.sh /system/bin/netwatch.sh; chmod 755 /system/bin/netwatch.sh; cp /data/local/tmp/irf.sh /system/bin/install-recovery.sh; chmod 755 /system/bin/install-recovery.sh; settings put global wifi_watchdog_on 0; pm enable com.yuu.settings/.MainActivity; setsid /system/bin/netwatch.sh >/dev/null 2>&1 &'" 2>&1 | head -3
    echo "=== VERIFY ==="
    $A -s $S shell "su -c 'ls -l /system/bin/netwatch.sh /system/bin/install-recovery.sh; tail -2 /system/bin/install-recovery.sh; settings get global wifi_watchdog_on'" 2>&1 | head -8
    echo "DEPLOY_DONE"
    exit 0
  fi
  sleep 2
done
echo "DEPLOY_FAILED"
