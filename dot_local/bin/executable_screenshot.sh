#!/usr/bin/env bash
# screenshot.sh region|screen|edit
# Saves to ~/Pictures/Screenshots and copies to the clipboard.
set -euo pipefail
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

case "${1:-region}" in
  region)
    geom=$(slurp) || exit 0            # Esc cancels
    grim -g "$geom" "$file" ;;
  screen)
    mon=$(hyprctl activeworkspace -j | sed -n 's/.*"monitor": "\([^"]*\)".*/\1/p')
    grim -o "$mon" "$file" ;;
  edit)
    geom=$(slurp) || exit 0
    grim -g "$geom" - | satty --filename - --output-filename "$file" --copy-command wl-copy
    exit 0 ;;
esac
wl-copy < "$file"
