#!/usr/bin/bash
# Super+Return: the terminal chosen under Avola settings, System, Default programs.
id=$(xdg-terminal-exec --print-id 2>/dev/null)
id=${id%%:*}
id=${id%.desktop}
[[ -n $id && $id != kitty ]] || exec bash "$(dirname "$0")/run-app.sh" kitty kitty
exec bash "$(dirname "$0")/run-app.sh" "$id" xdg-terminal-exec
