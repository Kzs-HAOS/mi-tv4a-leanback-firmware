#!/system/bin/sh
# Stage 2: repack patched ramdisk and flash to boot partition.
# rfs2/ already patched by stage 1. Runs entirely on-device.
LOG=/data/local/tmp/flash.log
exec >"$LOG" 2>&1
set -x

D=/data/local/tmp
RD_OFF=3432
SEEK=$((RD_OFF*4))

cd "$D/rfs2" || exit 1

# 1. Repack cpio to file (no pipe, avoids shell dying mid-pipe)
busybox cpio -o -H newc > "$D/rd.new.cpio"
cd "$D" || exit 1
ls -l "$D/rd.new.cpio"

# 2. gzip
busybox gzip -c -9 rd.new.cpio > "$D/rd.new.gz"
ls -l "$D/rd.new.gz"
busybox gzip -t "$D/rd.new.gz" && echo "GZIP_OK" || echo "GZIP_FAIL"

# 3. size check via ls+awk (busybox stat does not support -c)
NEWSZ=$(ls -l "$D/rd.new.gz" | busybox awk '{print $5}')
echo "NEW_SIZE=$NEWSZ"
if [ "$NEWSZ" -gt 1904932 ]; then
  echo "FATAL: too big, abort"
  exit 3
fi

# 4. Backup original boot (pre-created 666 file, minisu writes)
touch "$D/boot.bak2"; chmod 666 "$D/boot.bak2"
/sbin/su -c "dd if=/dev/block/boot of=$D/boot.bak2 bs=2048 count=10240"
ls -l "$D/boot.bak2"

# 5. Flash new ramdisk at offset, notrunc
/sbin/su -c "busybox dd if=$D/rd.new.gz of=/dev/block/boot bs=512 seek=$SEEK conv=notrunc"
echo "FLASH_DONE"

# 6. Verify gzip magic at ramdisk offset
/sbin/su -c "dd if=/dev/block/boot bs=512 skip=$RD_OFF count=1 2>/dev/null | dd bs=2 count=1 2>/dev/null | busybox hexdump -C"

echo "ALLDONE"
