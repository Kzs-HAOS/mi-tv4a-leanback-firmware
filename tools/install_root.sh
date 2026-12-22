#!/bin/bash
# Install SuperSU root into system.img (offline, via debugfs)
# Target: images/system.img
set -e

ROOT="/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07"
IMG="$ROOT/images/system.img"
SU="$ROOT/firmware/root/ss/arm/su"
APK="$ROOT/firmware/root/ss/common/Superuser.apk"
LABEL='u:object_r:system_file:s0'

echo "=== install root into $IMG ==="

# 1. su binary
debugfs -w -R "write $SU /xbin/su" "$IMG"
debugfs -w -R "sif /xbin/su mode 0104755" "$IMG"
debugfs -w -R "ea_set /xbin/su security.selinux \"$LABEL\"" "$IMG"
# symlink /bin/su -> /xbin/su
debugfs -w -R "symlink /xbin/su /bin/su" "$IMG"

# 2. Superuser APK
debugfs -w -R "mkdir /priv-app/Superuser" "$IMG"
debugfs -w -R "write $APK /priv-app/Superuser/Superuser.apk" "$IMG"
debugfs -w -R "sif /priv-app/Superuser/Superuser.apk mode 0100644" "$IMG"
debugfs -w -R "ea_set /priv-app/Superuser/Superuser.apk security.selinux \"$LABEL\"" "$IMG"

# 3. daemonsu + sugote (symlinks to su)
debugfs -w -R "symlink /system/xbin/su /xbin/daemonsu" "$IMG"
debugfs -w -R "symlink /system/xbin/su /xbin/sugote" "$IMG"

# 4. init.d daemon script (shell script, written via local temp)
cat > /tmp/99SuperSUDaemon <<'EOF'
#!/system/bin/sh
# SuperSU daemon auto-start
if [ ! -e /data/.su_daemon_started ]; then
    /system/xbin/su --daemon &
    echo 1 > /data/.su_daemon_started
fi
EOF
chmod 0755 /tmp/99SuperSUDaemon
debugfs -w -R "mkdir /etc/init.d" "$IMG"
debugfs -w -R "write /tmp/99SuperSUDaemon /etc/init.d/99SuperSUDaemon" "$IMG"
debugfs -w -R "sif /etc/init.d/99SuperSUDaemon mode 0100755" "$IMG"
debugfs -w -R "ea_set /etc/init.d/99SuperSUDaemon security.selinux \"$LABEL\"" "$IMG"

# 5. install-recovery.sh fallback
cat > /tmp/install-recovery.sh <<'EOF'
#!/system/bin/sh
/system/etc/init.d/99SuperSUDaemon
EOF
chmod 0755 /tmp/install-recovery.sh
debugfs -w -R "write /tmp/install-recovery.sh /etc/install-recovery.sh" "$IMG"
debugfs -w -R "sif /etc/install-recovery.sh mode 0100755" "$IMG"
debugfs -w -R "ea_set /etc/install-recovery.sh security.selinux \"$LABEL\"" "$IMG"

echo "=== VERIFY ==="
debugfs -R "stat /xbin/su" "$IMG" 2>&1 | head -8
debugfs -R "stat /priv-app/Superuser/Superuser.apk" "$IMG" 2>&1 | head -8
debugfs -R "stat /etc/init.d/99SuperSUDaemon" "$IMG" 2>&1 | head -8
