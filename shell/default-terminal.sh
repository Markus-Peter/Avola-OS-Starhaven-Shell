#!/usr/bin/bash
# Super+Return: the terminal chosen under Avola settings, System, Default programs.
# default-terminal.sh [folder to open it in]
id=$(xdg-terminal-exec --print-id 2>/dev/null)
id=${id%%:*}
id=${id%.desktop}
[[ -n $id && $id != kitty ]] || exec bash "$(dirname "$0")/run-app.sh" kitty kitty ${1:+--directory "$1"}
exec bash "$(dirname "$0")/run-app.sh" "$id" xdg-terminal-exec ${1:+--dir="$1"}
