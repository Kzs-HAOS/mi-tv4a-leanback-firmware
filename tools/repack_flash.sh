#!/system/bin/sh
# Repack patched rfs2 with find|cpio, then flash to boot. Runs detached via nohup.
LOG=/data/local/tmp/repack.log
exec >"$LOG" 2>&1
set -x

D=/data/local/tmp
SEEK=13728   # 3432 blocks * 4

cd "$D/rfs2" || exit 1

# cpio -o needs file list from stdin via find
find . | busybox cpio -o -H newc > "$D/rd.new.cpio"
ls -l "$D/rd.new.cpio"

cd "$D" || exit 1
busybox gzip -c -9 rd.new.cpio > "$D/rd.new.gz"
ls -l "$D/rd.new.gz"
busybox gzip -t "$D/rd.new.gz" && echo GZIP_OK || echo GZIP_FAIL

NEWSZ=$(ls -l "$D/rd.new.gz" | busybox awk '{print $5}')
echo "NEW_SIZE=$NEWSZ"
if [ "$NEWSZ" -lt 100000 ] || [ "$NEWSZ" -gt 1904932 ]; then
  echo "FATAL: bad size, abort"
  exit 3
fi

# Backup boot
touch "$D/boot.bak3"; chmod 666 "$D/boot.bak3"
/sbin/su -c "dd if=/dev/block/boot of=$D/boot.bak3 bs=2048 count=10240"
ls -l "$D/boot.bak3"

# Flash new ramdisk
/sbin/su -c "busybox dd if=$D/rd.new.gz of=/dev/block/boot bs=512 seek=$SEEK conv=notrunc"
echo FLASH_DONE

# Verify gzip magic at ramdisk offset
/sbin/su -c "dd if=/dev/block/boot bs=512 skip=3432 count=1 2>/dev/null | dd bs=2 count=1 2>/dev/null | busybox hexdump -C"

echo ALLDONE
