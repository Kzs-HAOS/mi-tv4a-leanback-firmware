import os, sys

p = "\\\\.\\PhysicalDrive5"
print("PATH:", p)
try:
    f = open(p, "rb")
    f.seek(0x11F000 * 512)
    b = f.read(32)
    print("BOOT@0x11F000 first32:", b[:16].hex(), repr(b[:8]))
    f.seek(0x12D000 * 512 + 0x400 + 0x38)
    magic = f.read(2)
    print("SYSTEM ext4 magic @+0x438:", magic.hex(), "(expect 53ef)")
    f.seek(0)
    mbr = f.read(512)
    print("MBR sig:", mbr[0x1FE:0x200].hex())
    f.close()
    print("RAW_READ_OK")
except Exception as e:
    print("ERR:", type(e).__name__, str(e))
