#!/usr/bin/env python3
"""Minimal Amlogic/Android boot.img unpack/repack (correct header offsets).
Usage:
  bootimg.py info <boot.img>
  bootimg.py unpack <boot.img> <outdir>
  bootimg.py repack <boot.img> <outdir> <new_boot.img>
"""
import sys, os, struct, gzip

BOOT_MAGIC = b'ANDROID!'

def parse_header(data):
    if data[:8] != BOOT_MAGIC:
        raise ValueError('not Android boot.img (magic=%r)' % data[:8])
    u = lambda off: struct.unpack_from('<I', data, off)[0]
    h = {
        'kernel_size':  u(8),
        'kernel_addr':  u(12),
        'ramdisk_size': u(16),
        'ramdisk_addr': u(20),
        'second_size':  u(24),
        'second_addr':  u(28),
        'tags_addr':    u(32),
        'page_size':    u(36),
        'reserved0':    u(40),
        'reserved1':    u(44),
    }
    # header version: v1+ stores version at offset 40
    hv = h['reserved0']
    h['header_version'] = hv if hv in (1, 2, 3) else 0
    return h

def align(x, page):
    return (x + page - 1) // page * page

def info(img):
    data = open(img, 'rb').read()
    h = parse_header(data)
    for k, v in h.items():
        print('%-16s 0x%X (%d)' % (k, v, v))
    # show name/cmdline areas
    print('name    :', data[48:64].rstrip(b'\x00'))
    print('cmdline :', data[64:576].rstrip(b'\x00')[:400])

def unpack(img, outdir):
    data = open(img, 'rb').read()
    h = parse_header(data)
    page = h['page_size']
    os.makedirs(outdir, exist_ok=True)
    print('header:', h)
    off = page  # header occupies first page
    kernel = data[off:off+h['kernel_size']]
    open(os.path.join(outdir, 'kernel'), 'wb').write(kernel)
    off += align(h['kernel_size'], page)
    ramdisk = data[off:off+h['ramdisk_size']]
    open(os.path.join(outdir, 'ramdisk.gz'), 'wb').write(ramdisk)
    try:
        raw = gzip.decompress(ramdisk)
        open(os.path.join(outdir, 'ramdisk.cpio'), 'wb').write(raw)
        print('ramdisk decompressed: %d bytes' % len(raw))
    except Exception as e:
        print('ramdisk gzip decompress failed:', e)
    off += align(h['ramdisk_size'], page)
    if h['second_size']:
        second = data[off:off+h['second_size']]
        open(os.path.join(outdir, 'second'), 'wb').write(second)
        print('second: %d bytes' % len(second))
        off += align(h['second_size'], page)
    # save full header (first page) for repack
    open(os.path.join(outdir, 'header.bin'), 'wb').write(data[:page])
    print('unpacked to', outdir)

def repack(outdir, out):
    hfile = os.path.join(outdir, 'header.bin')
    header = bytearray(open(hfile, 'rb').read())
    page = struct.unpack_from('<I', header, 36)[0]
    kernel = open(os.path.join(outdir, 'kernel'), 'rb').read()
    ramdisk = open(os.path.join(outdir, 'ramdisk.gz'), 'rb').read()
    struct.pack_into('<I', header, 8, len(kernel))
    struct.pack_into('<I', header, 16, len(ramdisk))
    out_data = bytearray(header)
    out_data.extend(b'\x00' * (page - len(out_data)))
    out_data.extend(kernel)
    out_data.extend(b'\x00' * (align(len(kernel), page) - len(kernel)))
    out_data.extend(ramdisk)
    out_data.extend(b'\x00' * (align(len(ramdisk), page) - len(ramdisk)))
    second = os.path.join(outdir, 'second')
    if os.path.exists(second) and os.path.getsize(second) > 0:
        s = open(second, 'rb').read()
        struct.pack_into('<I', header, 24, len(s))
        out_data.extend(s)
        out_data.extend(b'\x00' * (align(len(s), page) - len(s)))
    open(out, 'wb').write(out_data)
    print('repacked -> %s (%d bytes)' % (out, len(out_data)))

if __name__ == '__main__':
    if len(sys.argv) < 3:
        print(__doc__); sys.exit(1)
    cmd = sys.argv[1]
    if cmd == 'info': info(sys.argv[2])
    elif cmd == 'unpack': unpack(sys.argv[2], sys.argv[3])
    elif cmd == 'repack': repack(sys.argv[2], sys.argv[3])
    else: print(__doc__)
