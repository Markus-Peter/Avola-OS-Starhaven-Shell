#!/usr/bin/bash
# Starts a program in a unit of its own, named after its menu entry (see Apps.qml).
# run-app.sh <name of the menu entry> <command> ...
id=$(systemd-escape -- "$1")
shift
exec systemd-run --user --scope --quiet --collect --slice=app.slice --unit="app-$id-$(printf '%x' "$RANDOM$RANDOM").scope" -- "$@"
