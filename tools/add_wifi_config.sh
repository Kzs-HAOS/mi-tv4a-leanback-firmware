#!/bin/bash
# 在解包的 ramdisk 中预置 kzs1 WiFi 配置，让框架自动连接
# 基于当前 boot.img 解包内容 boot_wifi_work/ramdisk.cpio
set -e
cd /mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07

W=/tmp/wifi_ramdisk        # 工作副本
SRC=boot_wifi_work/ramdisk.cpio
LABEL='u:object_r:wifi_data_file:s0'

echo "=== 1. 从当前 boot 解包 ramdisk 到工作目录 ==="
rm -rf "$W"
mkdir -p "$W"
cd "$W"
cpio -id --quiet < "/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/$SRC"
chmod -R u+w .
echo "解包完成: $(ls | wc -l) 项"

echo "=== 2. 生成 wpa_supplicant.conf 模板 ==="
cat > wpa_supplicant.conf <<'EOF'
ctrl_interface=DIR=/data/misc/wifi/sockets GROUP=wifi
update_config=1
network={
	ssid="kzs1"
	psk="<WIFI_PASSWORD>"
	key_mgmt=WPA-PSK
	priority=2
}
EOF
chmod 644 wpa_supplicant.conf

echo "=== 3. 生成 WifiConfigStore.xml (Android 6.0 格式) ==="
cat > WifiConfigStore.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<NetworkList>
<Network>
<WifiConfiguration>
<string name="ConfigKey">&quot;kzs1&quot;WPA_PSK</string>
<string name="SSID">&quot;kzs1&quot;</string>
<string name="PreSharedKey">&quot;<WIFI_PASSWORD>&quot;</string>
<int name="KeyMgmt">2</int>
<int name="Status">0</int>
<bool name="HiddenSSID">false</bool>
<int name="Priority">2</int>
</WifiConfiguration>
</Network>
</NetworkList>
EOF
chmod 644 WifiConfigStore.xml

echo "=== 4. 修改 init.rc: post-fs-data 阶段写入配置 ==="
python3 - <<'PY'
p='init.rc'
s=open(p).read()
marker='# ==== WIFI kzs1 autoconnect'
if marker in s:
    s=s[:s.index(marker)]
# 在 mkdir /data/misc/wifi/wpa_supplicant 之后插入
anchor='    mkdir /data/misc/wifi/wpa_supplicant 0770 wifi wifi'
ins = anchor + '''

# ==== WIFI kzs1 autoconnect: seed config before framework starts ====
    copy /wpa_supplicant.conf /data/misc/wifi/wpa_supplicant.conf
    chown wifi wifi /data/misc/wifi/wpa_supplicant.conf
    chmod 660 /data/misc/wifi/wpa_supplicant.conf
    copy /WifiConfigStore.xml /data/misc/wifi/WifiConfigStore.xml
    chown wifi wifi /data/misc/wifi/WifiConfigStore.xml
    chmod 660 /data/misc/wifi/WifiConfigStore.xml
    restorecon /data/misc/wifi/wpa_supplicant.conf
    restorecon /data/misc/wifi/WifiConfigStore.xml'''
if anchor in s:
    s=s.replace(anchor, ins, 1)
    print('inserted after wifi mkdir')
else:
    print('WARN: anchor not found')
open(p,'w').write(s)
print('init.rc new len', len(s))
PY

echo "=== 5. 修正权限 (关键: init 必须以 644/755 打包, 否则 secure 跳过) ==="
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;
chmod 755 init sbin/adbd 2>/dev/null || true
chmod 644 wpa_supplicant.conf WifiConfigStore.xml

echo "=== 6. 打包 cpio + gzip ==="
O=/mnt/c/Users/Km070/WorkBuddy/2026-12-19-15-55-07/boot_wifi_work
find . | sort | cpio -o -H newc --quiet > "$O/ramdisk.cpio.wifi"
gzip -n -c "$O/ramdisk.cpio.wifi" > "$O/ramdisk.gz.wifi"
echo "ramdisk.gz.wifi size: $(stat -c %s "$O/ramdisk.gz.wifi")"

echo "=== 7. 验证 cpio 内容 ==="
cpio -itv < "$O/ramdisk.cpio.wifi" 2>/dev/null | grep -E 'wpa_supplicant.conf|WifiConfigStore.xml| ./init$|pc_adbkey.pub'
echo "=== DONE ==="
