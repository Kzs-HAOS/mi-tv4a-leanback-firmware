#!/bin/bash
cd "C:/Users/Km070/WorkBuddy/2026-12-19-15-55-07"
A="tools/scrcpy/scrcpy-win64-v1.25/adb.exe"
for i in $(seq 1 120); do
  MSYS2_ARG_CONV_EXCL='*' $A connect 10.0.0.1:5555 >/dev/null 2>&1
  ST=$(MSYS2_ARG_CONV_EXCL='*' $A -s 10.0.0.1:5555 get-state 2>/dev/null | head -1)
  if [ "$ST" = "device" ]; then
    echo "CONNECTED at try $i"
    MSYS2_ARG_CONV_EXCL='*' $A -s 10.0.0.1:5555 push tools/adb_daemon.sh /data/local/tmp/adb_daemon.sh 2>&1 | tail -2
    echo "PUSH_DONE"
    exit 0
  fi
  sleep 3
done
echo "FAILED_ALL"
