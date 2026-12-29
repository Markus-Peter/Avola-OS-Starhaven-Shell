#!/usr/bin/bash
# The window in use: out of the tiles into the middle of the screen, or back.
# $1 and $2: width and height of the floating window.
set -euo pipefail
hyprctl dispatch "hl.dsp.window.float({ action = 'toggle' })"
if hyprctl activewindow -j | grep -q '"floating": true'; then
    hyprctl dispatch "hl.dsp.window.resize({ x = $1, y = $2 })"
    hyprctl dispatch "hl.dsp.window.center()"
fi
