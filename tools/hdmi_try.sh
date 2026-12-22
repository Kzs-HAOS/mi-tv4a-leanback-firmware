#!/bin/bash
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07
IMG=images/system.img
LABEL='u:object_r:system_file:s0'

echo "=== HDMI software-layer attempt: enable hdmi_out display mode ==="
debugfs -R "dump /etc/tvconfig.conf /tmp/tvconfig.new" "$IMG" 2>/dev/null
# 解除 tvin.display.mode.type = hdmi_out 的注释（软件层唯一可用的输出模式选项）
sed -i 's/^#tvin\.display\.mode\.type = hdmi_out/tvin.display.mode.type = hdmi_out/' /tmp/tvconfig.new
echo "--- changed line ---"
grep -i 'display.mode.type' /tmp/tvconfig.new

debugfs -w -R "rm /etc/tvconfig.conf" "$IMG" 2>/dev/null
debugfs -w -R "write /tmp/tvconfig.new /etc/tvconfig.conf" "$IMG" 2>/dev/null
debugfs -w -R "sif /etc/tvconfig.conf mode 0100644" "$IMG" 2>/dev/null
debugfs -w -R "ea_set /etc/tvconfig.conf security.selinux \"$LABEL\"" "$IMG" 2>/dev/null
echo "tvconfig.conf updated"

echo "=== verify ==="
debugfs -R "cat /etc/tvconfig.conf" "$IMG" 2>/dev/null | grep -i 'display.mode.type'
