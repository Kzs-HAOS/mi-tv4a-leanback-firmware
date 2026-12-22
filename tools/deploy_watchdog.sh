#!/bin/bash
# Deploy network self-healing daemon whenever ADB link is up.
cd "C:/Users/Km070/WorkBuddy/2026-12-19-15-55-07"
A="tools/scrcpy/scrcpy-win64-v1.25/adb.exe"
S="10.0.0.1:5555"
for i in $(seq 1 200); do
  MSYS2_ARG_CONV_EXCL='*' $A connect $S >/dev/null 2>&1
  ST=$(MSYS2_ARG_CONV_EXCL='*' $A -s $S get-state 2>/dev/null | head -1)
  if [ "$ST" = "device" ]; then
    echo "=== LINK UP at try $i ==="
    # push daemon
    MSYS2_ARG_CONV_EXCL='*' $A -s $S push tools/adb_daemon.sh /data/local/tmp/adb_daemon.sh
    # verify push size
    SZ=$(MSYS2_ARG_CONV_EXCL='*' $A -s $S shell "wc -c /data/local/tmp/adb_daemon.sh" 2>/dev/null | tr -d '\r')
    echo "PUSHED size=$SZ"
    if echo "$SZ" | grep -q 1725; then
      echo "=== deploy + start ==="
      MSYS2_ARG_CONV_EXCL='*' $A -s $S shell "chmod 755 /data/local/tmp/adb_daemon.sh; sh /data/local/tmp/adb_daemon.sh >/dev/null 2>&1 &" 
      echo "DEPLOY_OK"
      exit 0
    fi
  fi
  sleep 2
done
echo "ALL_FAIL"
