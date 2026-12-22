#!/bin/bash
# 在 boot ramdisk 中注入: SELinux permissive + root suinit + USB 双模式 + adbd 修复
# 保留已有 WiFi 配置与 ADB no-auth 块
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

W=/tmp/root_ramdisk
SRC=boot_wifi_work/ramdisk.cpio.wifi
OUT=boot_wifi_work

echo "=== 1. 解包当前 boot ramdisk ==="
rm -rf "$W"; mkdir -p "$W"; cd "$W"
cpio -id --quiet < "/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/$SRC"
chmod -R u+w .

echo "=== 2. 注入 su / supolicy / libsupol 到 ramdisk /sbin ==="
SU=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/arm/su
SUPOLICY=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/arm/supolicy
LIBSUPOL=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/firmware/root/ss/arm/libsupol.so
cp "$SU" sbin/su
cp "$SUPOLICY" sbin/supolicy
cp "$LIBSUPOL" sbin/libsupol.so
chmod 0755 sbin/su sbin/supolicy
chmod 0644 sbin/libsupol.so

echo "=== 3. patch init.rc: early-init 设 permissive + post-fs-data patch sepolicy ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()

# --- early-init: 强制 permissive (init 以 root 执行 write) ---
marker1='# ==== ROOT: SELinux permissive'
if marker1 in s:
    s=s[:s.index(marker1)]
block1='''
# ==== ROOT: SELinux permissive (init root writes enforce=0) ====
on early-init
    write /sys/fs/selinux/enforce 0
    setprop selinux.reload_policy 1
'''
s = s + block1

# --- post-fs-data: supolicy patch live policy + 启动 su daemon ---
block2='''
# ==== ROOT: patch live sepolicy permissive + start su daemon ====
on property:sys.boot_completed=1
    export LD_LIBRARY_PATH /sbin
    exec u:r:init:s0 root root -- /sbin/supolicy --live "permissive *"
    exec u:r:init:s0 root root -- /system/xbin/su --daemon
    setprop ro.root.status 1
'''
s = s + block2
open(p,'w').write(s)
print('init.rc len', len(s))
PY

echo "=== 4. default.prop: root + USB gadget 双 function 能力 ==="
python3 - <<'PY'
p='default.prop'
s=open(p).read()
# 保留 host 主模式(刷机读U盘所需)，仅启用 configfs gadget 双 function 能力
# 使设备具备 mtp+adb 双 function 能力，需要时可切换，不破坏 host
lines=s.split('\n')
out=[]
seen_cfg=set()
for ln in lines:
    key=ln.split('=')[0] if '=' in ln else None
    if key in ('persist.sys.usb.config','sys.usb.configfs','sys.usb.controller'):
        if key in seen_cfg:
            continue
        seen_cfg.add(key)
    out.append(ln)
s='\n'.join(out)
# 追加双 function 能力声明(不覆盖 host 读盘)
if 'sys.usb.configfs' not in s:
    s += '\n# USB dual-function gadget capability (mtp+adb)\n'
    s += 'sys.usb.configfs=1\n'
if 'sys.usb.controller' not in s:
    s += 'sys.usb.controller=dwc3\n'
open(p,'w').write(s)
print(s)
PY

echo "=== 5. 修正权限 (关键: 644/755) ==="
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;
chmod 755 init sbin/adbd sbin/su sbin/supolicy 2>/dev/null || true
chmod 644 sbin/libsupol.so default.prop wpa_supplicant.conf WifiConfigStore.xml 2>/dev/null || true

ABS=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work

echo "=== 6. 打包 cpio + gzip ==="
find . | sort | cpio -o -H newc --quiet > "$ABS/ramdisk.cpio.root"
gzip -n -c "$ABS/ramdisk.cpio.root" > "$ABS/ramdisk.gz.root"
echo "ramdisk.gz.root size: $(stat -c %s "$ABS/ramdisk.gz.root")"

echo "=== 7. 复制 boot 组件到新工作目录用于 repack ==="
mkdir -p "$ABS/root_work"
cp "$ABS/header.bin" "$ABS/root_work/header.bin"
cp "$ABS/kernel" "$ABS/root_work/kernel"
cp "$ABS/second" "$ABS/root_work/second"
cp "$ABS/ramdisk.gz.root" "$ABS/root_work/ramdisk.gz"

echo "=== 8. 修改 header cmdline 加 permissive ==="
python3 - <<'PY'
import struct
p='/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work/root_work/header.bin'
h=bytearray(open(p,'rb').read())
cmd=b'androidboot.selinux=permissive androidboot.verifiedbootstate=orange'
h[64:64+len(cmd)]=cmd
open(p,'wb').write(h)
print('cmdline set:', bytes(h[64:64+len(cmd)]))
PY

echo "=== DONE ==="
