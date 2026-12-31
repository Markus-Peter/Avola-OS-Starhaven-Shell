#!/usr/bin/bash
# Starts the shell. Its own icon set must be one that stays: ours change with the colours (Icons.qml).
theme=$(gsettings get org.gnome.desktop.interface icon-theme | tr -d "'")
case $theme in
    "" | Avola-Tinted-* | avola-folders-*) theme=Adwaita ;;
esac
export QS_ICON_THEME=$theme
exec quickshell -p "$(dirname "$0")"
