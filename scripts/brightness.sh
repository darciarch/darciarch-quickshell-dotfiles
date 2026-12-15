#!/usr/bin/env bash
# Change the screen brightness through logind, so neither root nor the "video" group is needed.
# Usage: brightness.sh up|down [step in percent, default 5]
set -euo pipefail

case "${1:-}" in
    up)   sign=1 ;;
    down) sign=-1 ;;
    *)    echo "Usage: ${0##*/} up|down [step]" >&2; exit 2 ;;
esac
step="${2:-5}"

for dev in /sys/class/backlight/*; do
    [[ -e "$dev/brightness" ]] && break
done
[[ -e "$dev/brightness" ]] || { echo "No backlight device found" >&2; exit 1; }

# Steps follow a perceptual curve (exponent 4, same as "brightnessctl -e4"); never go below 2 (screen off)
new=$(awk -v cur="$(<"$dev/brightness")" -v max="$(<"$dev/max_brightness")" -v d="$((sign * step))" 'BEGIN {
    p = (cur / max) ^ 0.25 + d / 100
    if (p < 0) p = 0
    if (p > 1) p = 1
    n = int(p ^ 4 * max + 0.5)
    if (n == cur) n += (d > 0) ? 1 : -1
    if (n < 2) n = 2
    if (n > max) n = max
    print n
}')

busctl call org.freedesktop.login1 /org/freedesktop/login1/session/auto \
    org.freedesktop.login1.Session SetBrightness ssu backlight "${dev##*/}" "$new"
