#!/usr/bin/bash
# Claude Code in a terminal window. It is installed per user, by PTLA-portal.
here=$(dirname "$0")
PATH="$HOME/.local/bin:$PATH"
if command -v claude >/dev/null; then
    exec bash "$here/run-app.sh" avola-claude kitty --class avola-claude --title Claude claude
fi
exec bash "$here/run-app.sh" io.github.markuspeter.PTLA ptla
