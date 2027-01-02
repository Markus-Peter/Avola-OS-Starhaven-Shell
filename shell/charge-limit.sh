#!/usr/bin/bash
# Charge the battery only to about 80 %, for a laptop that is mostly plugged in.
#   charge-limit.sh          prints "on" or "off", nothing where the laptop cannot do it
#   charge-limit.sh on|off   sets it, then prints what is set
# TUXEDO laptops: their service keeps the choice (its charging mode "stationary").
# Others: UPower, which keeps it as well.
set -uo pipefail
tuxedo=/sys/devices/platform/tuxedo_keyboard/charging_profile
ask() { timeout 10 busctl --system --json=short "$@" 2>/dev/null; }
tccd() { ask call com.tuxedocomputers.tccd /com/tuxedocomputers/tccd com.tuxedocomputers.tccd "$@"; }

if grep -qw stationary "$tuxedo/charging_profiles_available" 2>/dev/null; then
    case ${1:-} in
        on) tccd SetChargingProfile s stationary >/dev/null ;;
        off) tccd SetChargingProfile s high_capacity >/dev/null ;;
    esac
    [[ $(<"$tuxedo/charging_profile") == stationary ]] && echo on || echo off
    exit
fi

upower=org.freedesktop.UPower
for battery in $(ask call $upower /org/freedesktop/UPower $upower EnumerateDevices | grep -o '/org/[A-Za-z0-9_/]*battery_BAT[A-Za-z0-9_]*'); do
    [[ $(ask get-property $upower "$battery" $upower.Device ChargeThresholdSupported) == *true* ]] || continue
    case ${1:-} in
        on) ask call $upower "$battery" $upower.Device EnableChargeThreshold b true >/dev/null ;;
        off) ask call $upower "$battery" $upower.Device EnableChargeThreshold b false >/dev/null ;;
    esac
    [[ $(ask get-property $upower "$battery" $upower.Device ChargeThresholdEnabled) == *true* ]] && echo on || echo off
    exit
done
