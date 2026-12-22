#!/system/bin/sh
# 守护：ADB 端口稳定保活 + 最强性能开机一次性应用；WiFi 配置由开机钩子保证
# 性能只在启动时应用一次，避免与 thermal 温控反复拉锯造成卡顿
/system/bin/sh /system/bin/perfmax.sh 2>/dev/null

while true; do
    # 1) 保持 Settings 组件可用
    pm enable com.yuu.settings/.MainActivity 2>/dev/null

    # 2) 关闭 WiFi watchdog，防止 framework 把 kzs 配置改回 kzs1
    settings put global wifi_watchdog_on 0 2>/dev/null

    # 3) ADB TCP 端口保活：只设属性，端口没监听时温和拉起，绝不 kill adbd
    setprop service.adb.tcp.port 5555 2>/dev/null
    grep -qi 15B3 /proc/net/tcp 2>/dev/null || start adbd 2>/dev/null

    sleep 5
done
