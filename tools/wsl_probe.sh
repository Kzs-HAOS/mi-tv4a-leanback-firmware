#!/bin/bash
for d in /dev/sd[a-z]; do
  sz=$(blockdev --getsize64 "$d" 2>/dev/null)
  if [ -n "$sz" ]; then
    echo "$d : $((sz/1024/1024/1024)) GiB ($sz bytes)"
  fi
done
echo "=== fdisk -l ==="
fdisk -l 2>/dev/null | grep -E '^Disk /dev/sd|^[0-9]+G|GiB' | head -20
