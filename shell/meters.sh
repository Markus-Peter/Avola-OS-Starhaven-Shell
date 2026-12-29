#!/usr/bin/bash
# One line every two seconds: cpu% memory% temperature gpu% bytes-down/s bytes-up/s.
# -1 where the machine does not tell.
last_total=0 last_idle=0 last_rx=0 last_tx=0
temp_file=
for dir in /sys/class/hwmon/hwmon*; do
    case $(cat "$dir/name" 2>/dev/null) in
        k10temp | coretemp) temp_file=$dir/temp1_input ;;
    esac
done
while true; do
    read -r _ user nice system idle iowait irq softirq steal _ </proc/stat
    total=$((user + nice + system + idle + iowait + irq + softirq + steal))
    rest=$((idle + iowait))
    cpu=0
    ((total > last_total)) && cpu=$((100 - 100 * (rest - last_idle) / (total - last_total)))
    last_total=$total last_idle=$rest

    mem=$(awk '/^MemTotal/ {t=$2} /^MemAvailable/ {a=$2} END {printf "%d", 100 - 100 * a / t}' /proc/meminfo)
    temp=-1
    [[ -r $temp_file ]] && temp=$(($(<"$temp_file") / 1000))
    gpu=-1
    for file in /sys/class/drm/card*/device/gpu_busy_percent; do
        [[ -r $file ]] && gpu=$(<"$file") && break
    done
    read -r rx tx < <(awk -F'[: ]+' 'NR > 2 { sub(/^ +/, ""); if ($1 != "lo") { r += $2; t += $10 } } END {printf "%.0f %.0f\n", r, t}' /proc/net/dev)
    down=0 up=0
    ((last_rx > 0 && rx >= last_rx)) && down=$(((rx - last_rx) / 2))
    ((last_tx > 0 && tx >= last_tx)) && up=$(((tx - last_tx) / 2))
    last_rx=$rx last_tx=$tx

    echo "$cpu $mem $temp $gpu $down $up"
    sleep 2
done
