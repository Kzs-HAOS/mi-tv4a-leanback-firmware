#!/system/bin/sh
# perfmax v2: 开机应用一次的稳定最强性能配置
# 只设最高频上限 + performance governor，不锁 min_freq，把频率控制权完整交给 thermal
MAX=1512000
MIN=250000
for c in 0 1 2 3; do
    [ -w /sys/devices/system/cpu/cpu$c/cpufreq/scaling_governor ] || continue
    echo $MIN > /sys/devices/system/cpu/cpu$c/cpufreq/scaling_min_freq 2>/dev/null
    echo $MAX > /sys/devices/system/cpu/cpu$c/cpufreq/scaling_max_freq 2>/dev/null
    echo performance > /sys/devices/system/cpu/cpu$c/cpufreq/scaling_governor 2>/dev/null
    echo 1 > /sys/devices/system/cpu/cpu$c/cpufreq/hmp_boost 2>/dev/null
done
# GPU 自动调频：负载时上 666MHz 顶频，温控降频时平滑下降
echo 3 > /sys/class/mpgpu/max_freq 2>/dev/null
echo 0 > /sys/class/mpgpu/min_freq 2>/dev/null
echo 1 > /sys/class/mpgpu/scale_mode 2>/dev/null
# I/O 调度
echo deadline > /sys/block/mmcblk0/queue/scheduler 2>/dev/null
echo 512 > /sys/block/mmcblk0/queue/nr_requests 2>/dev/null
echo 512 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null
