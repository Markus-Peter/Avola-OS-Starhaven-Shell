#!/usr/bin/bash
# Shows or hides the terminal that drops down over the right half.
if pgrep -u "$UID" -f '^kitty --class avola-dropdown' >/dev/null; then
    exec hyprctl dispatch 'hl.dsp.workspace.toggle_special("avola-term")'
else
    exec bash "$(dirname "$0")/run-app.sh" kitty kitty --class avola-dropdown
fi
