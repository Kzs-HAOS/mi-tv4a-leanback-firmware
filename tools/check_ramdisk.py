#!/usr/bin/env python3
"""Inspect an Android ramdisk.gz (newc cpio) without extracting to disk."""
import sys, gzip, stat

path = sys.argv[1] if len(sys.argv) > 1 else 'images/ramdisk.final.gz'
data = gzip.open(path, 'rb').read()
print('uncompressed', len(data))

pos = 0
entries = []
while pos < len(data):
    if data[pos:pos + 6] not in (b'070701', b'070702'):
        print('BAD_MAGIC at', hex(pos), data[pos:pos + 6])
        break
    h = data[pos:pos + 110].decode('ascii')
    vals = [int(h[i:i + 8], 16) for i in range(6, 110, 8)]
    ino, mode, uid, gid, nlink, mtime, filesize, devmaj, devmin, rdevmaj, rdevmin, namelen, check = vals
    name = data[pos + 110:pos + 110 + namelen - 1].decode('utf-8', 'replace')
    dstart = (pos + 110 + namelen + 3) // 4 * 4
    dend = (dstart + filesize + 3) // 4 * 4
    entries.append((name, mode, uid, gid, filesize, dstart))
    pos = dend

for name, mode, uid, gid, size, off in entries:
    if name in ('init', 'init.rc', 'default.prop', 'sbin/su') or 'supersu' in name.lower():
        print(f'{name:40s} mode={stat.S_IMODE(mode):04o} uid={uid} gid={gid} size={size}')

want = [e for e in entries if e[0] == 'init.rc']
if want:
    rc = data[want[0][5]:want[0][5] + want[0][4]].decode('utf-8', 'replace')
    for needle in ('service daemonsu', 'chattr -i', 'copy /sbin/su', 'service.adb.tcp.port 5555'):
        print(f'{needle!r}: {rc.count(needle)}')
print('entries', len(entries))
