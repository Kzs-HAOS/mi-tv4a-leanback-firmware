#!/system/bin/sh
# Rebuild boot ramdisk on-device to add SuperSU daemonsu service.
# Usage: sh rebuild_ramdisk_device.sh [dry|write]
#   dry  = extract, patch, repack only (no flash)
#   write = also dd ramdisk back to boot partition

LOG=/data/local/tmp/rebuild.log
exec >"$LOG" 2>&1
set -x

MODE=$1
D=/data/local/tmp
RD_OFF=3432          # 3432 * 2048 = 0x6B4000 ramdisk offset
RD_MAX=1904932       # original ramdisk_size (0x1CF514) safety cap

cd "$D" || exit 1
echo "=== MODE=$MODE ==="

# 1. Extract current ramdisk.gz from boot (through pre-created 666 file trick)
if [ ! -s "$D/rd.gz" ]; then
  touch "$D/rd.gz"; chmod 666 "$D/rd.gz"
  /sbin/su -c "dd if=/dev/block/boot of=$D/rd.gz bs=2048 skip=$RD_OFF count=1024"
fi
ls -l "$D/rd.gz"
busybox gzip -t "$D/rd.gz" && echo "GZIP_OK" || echo "GZIP_FAIL"

# 2. Decompress to cpio
busybox gzip -dc "$D/rd.gz" > "$D/rd.cpio"
ls -l "$D/rd.cpio"
busybox hexdump -C -n 6 "$D/rd.cpio" | head -1

# 3. Extract cpio with BUSYBOX (toybox cpio failed with 'error: closed')
rm -rf "$D/rfs2"
mkdir -p "$D/rfs2"
cd "$D/rfs2" || exit 1
busybox cpio -i -F "$D/rd.cpio"
echo "--- extracted files ---"
ls -l init init.rc default.prop sbin/su 2>&1

# 4. Verify critical files present
if [ ! -f init.rc ] || [ ! -f init ]; then
  echo "FATAL: init.rc or init missing after cpio extract"
  exit 2
fi

# 5. Patch init.rc: append daemonsu service block (idempotent)
if ! grep -q 'service daemonsu' init.rc; then
  echo '' >> init.rc
  echo 'service daemonsu /system/xbin/daemonsu --auto-daemon' >> init.rc
  echo '    class late_start' >> init.rc
  echo '    user root' >> init.rc
  echo '    group root' >> init.rc
  echo '    oneshot' >> init.rc
  echo '    seclabel u:r:init:s0' >> init.rc
fi
echo "--- patched tail ---"
tail -12 init.rc

# 6. Fix permissions (critical: init 755, rc 644, su 4755)
chmod 755 init
chmod 644 init.rc default.prop
chmod 4755 sbin/su 2>/dev/null
echo "--- perms ---"
busybox stat -c '%a %n' init init.rc default.prop sbin/su 2>&1

# 7. Repack cpio + gzip (write to temp then gzip, avoid long pipe)
busybox cpio -o -H newc > "$D/rd.new.cpio"
cd "$D" || exit 1
busybox gzip -c -9 rd.new.cpio > "$D/rd.new.gz"
ls -l "$D/rd.new.gz"
busybox gzip -t "$D/rd.new.gz" && echo "NEWRD_GZIP_OK" || echo "NEWRD_GZIP_FAIL"
NEWSZ=$(ls -l "$D/rd.new.gz" | busybox awk '{print $5}')
echo "NEW_RAMDISK_SIZE=$NEWSZ MAX=$RD_MAX"

if [ "$NEWSZ" -gt "$RD_MAX" ]; then
  echo "FATAL: new ramdisk exceeds original size, abort flash"
  echo "ABORT"
  exit 3
fi

if [ "$MODE" = "write" ]; then
  # 8. Backup original boot first (init context, to shell-writable file)
  touch "$D/boot.bak"; chmod 666 "$D/boot.bak"
  /sbin/su -c "dd if=/dev/block/boot of=$D/boot.bak bs=2048 count=10240"
  ls -l "$D/boot.bak"

  # 9. Write new ramdisk back with busybox dd conv=notrunc
  #    bs=512, seek = RD_OFF*4 = 13728
  /sbin/su -c "busybox dd if=$D/rd.new.gz of=/dev/block/boot bs=512 seek=$((RD_OFF*4)) conv=notrunc"
  echo "FLASH_DONE"

  # 10. Verify magic at ramdisk offset
  /sbin/su -c "dd if=/dev/block/boot bs=512 skip=$RD_OFF count=1 2>/dev/null | dd bs=2 count=1 2>/dev/null | busybox hexdump -C"
else
  echo "DRY_RUN_DONE (no flash)"
fi
echo "ALLDONE"
