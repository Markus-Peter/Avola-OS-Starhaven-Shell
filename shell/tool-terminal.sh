#!/usr/bin/bash
# A command-line tool from PTLA-portal in a terminal window.
# tool-terminal.sh <name of the menu entry> <program> run|help
# "run" starts it. "help" shows what it can do and leaves a prompt to use it.
here=$(dirname "$0")
PATH="$HOME/.local/bin:/home/linuxbrew/.linuxbrew/bin:$PATH"
name=${2##*/}
if [[ $3 == run ]]; then
    set -- "$1" bash -c '"$0"; code=$?; (( code == 0 )) || read -rp "It stopped with an error. Press Enter to close this window. "' "$2"
else
    set -- "$1" bash -c '"$0" --help 2>&1 | head -n 40; echo; echo "Type  $1  and what it should do."; exec bash' "$2" "$name"
fi
entry=$1
shift
exec bash "$here/run-app.sh" "$entry" kitty --class "$entry" --title "$name" "$@"
