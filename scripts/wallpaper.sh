#!/usr/bin/env bash
# wallpaper.sh <image>: shows it on every monitor and keeps it for the next login
# and for the lock screen.

image=$1
[ -f "$image" ] || exit 1

hyprctl monitors -j | jq -r '.[].name' | while read -r monitor; do
    hyprctl hyprpaper wallpaper "$monitor, $image, cover"
done

# Only the first path in each file, which is the wallpaper
escaped=$(printf '%s' "$image" | sed 's/[&|\\]/\\&/g')
for config in "$HOME/.config/hypr/hyprpaper.conf" "$HOME/.config/hypr/hyprlock.conf"; do
    [ -f "$config" ] && sed -i "0,/^\( *path *= *\).*/s|^\( *path *= *\).*|\1$escaped|" "$config"
done
