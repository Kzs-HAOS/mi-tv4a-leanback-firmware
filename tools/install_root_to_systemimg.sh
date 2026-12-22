#!/bin/bash
# 把静态 su 植入 PC 上的 system.img（root 做进 system 镜像）
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
SU=firmware/root/minisu/minisu_static

echo "=== backup before ==="
[ -f images/system.img.bak_before_static_su ] || cp -f "$IMG" images/system.img.bak_before_static_su

echo "=== write /xbin/su ==="
debugfs -w -R "write $SU /xbin/su" "$IMG"
debugfs -w -R "sif /xbin/su mode 0104755" "$IMG"
debugfs -w -R "sif /xbin/su uid 0" "$IMG"
debugfs -w -R "sif /xbin/su gid 0" "$IMG"
debugfs -w -R "ea_set /xbin/su system.posix_acl_access 0x00" "$IMG" 2>/dev/null || true

echo "=== write /bin/su ==="
debugfs -w -R "mkdir /bin" "$IMG" 2>/dev/null || true
debugfs -w -R "write $SU /bin/su" "$IMG"
debugfs -w -R "sif /bin/su mode 0104755" "$IMG"
debugfs -w -R "sif /bin/su uid 0" "$IMG"
debugfs -w -R "sif /bin/su gid 0" "$IMG"

echo "=== verify ==="
debugfs -R "stat /xbin/su" "$IMG" 2>/dev/null | grep -E 'Mode:|User:|Group:|Size:'
debugfs -R "stat /bin/su" "$IMG" 2>/dev/null | grep -E 'Mode:|User:|Group:|Size:'
echo "=== DONE ==="
