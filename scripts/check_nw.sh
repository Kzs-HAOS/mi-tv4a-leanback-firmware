#!/system/bin/sh
n=0
for p in $(ls /proc | grep -E '^[0-9]+$'); do
  c=$(cat /proc/$p/cmdline 2>/dev/null | tr '\0' ' ')
  case "$c" in
    *netwatch.sh*)
      st=$(grep '^State:' /proc/$p/status 2>/dev/null | awk '{print $2}')
      echo "netwatch PID=$p state=$st cmd=$c"
      n=$((n+1))
      ;;
  esac
done
echo "TOTAL=$n"
