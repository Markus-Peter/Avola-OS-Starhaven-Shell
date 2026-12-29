# Hands the shell's colours to the programs: terminal, GTK programs, dark or
# light (Firefox and Files follow that), and the mouse pointer.
# Called by the shell with one argument, a JSON object.
import json
import os
import subprocess
import sys
from pathlib import Path

import pointer

MARK = "/* avola-colours: rewritten by the Avola settings */"

look = json.loads(sys.argv[1])
home = Path.home()
config = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
icons = Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share") / "icons"


def run(*command):
    subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def hex6(colour):
    return "#" + colour[-6:]


c = {name: hex6(value) for name, value in look["colours"].items()}

(config / "avola").mkdir(parents=True, exist_ok=True)
(config / "avola/kitty.conf").write_text(
    f"background {c['field']}\nforeground {c['text']}\ncursor {c['accent']}\n"
    f"selection_background {c['accent']}\nselection_foreground {c['onAccent']}\n"
    f"url_color {c['accent']}\nactive_tab_background {c['accent']}\nactive_tab_foreground {c['onAccent']}\n")
run("pkill", "-USR1", "-x", "kitty")

names = {
    "accent_color": "accent", "accent_bg_color": "accent", "accent_fg_color": "onAccent",
    "window_bg_color": "window", "window_fg_color": "text",
    "view_bg_color": "field", "view_fg_color": "text",
    "headerbar_bg_color": "card", "headerbar_fg_color": "text",
    "sidebar_bg_color": "card", "sidebar_fg_color": "text",
    "popover_bg_color": "card", "popover_fg_color": "text",
    "theme_selected_bg_color": "accent", "theme_selected_fg_color": "onAccent",
}
css = MARK + "\n" + "".join(f"@define-color {name} {c[role]};\n" for name, role in names.items())
for version in ("gtk-3.0", "gtk-4.0"):
    file = config / version / "gtk.css"
    # A file of your own stays as it is.
    if not file.exists() or file.read_text().startswith(MARK):
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(css)

interface = "org.gnome.desktop.interface"
light = look["mode"] == "light"
run("gsettings", "set", interface, "color-scheme", "prefer-light" if light else "prefer-dark")
run("gsettings", "set", interface, "gtk-theme", "Adwaita" if light else "Adwaita-dark")

template = Path(look["theme"]) / "pointer"
if template.is_dir():
    icons.mkdir(parents=True, exist_ok=True)
    name = pointer.make(template, icons, look["mode"], c["accent"], c["field"] if not light else c["window"],
                        look["shape"], look["busy"])
    size = str(look["size"])
    run("gsettings", "set", interface, "cursor-theme", name)
    run("gsettings", "set", interface, "cursor-size", size)
    run("hyprctl", "setcursor", name, size)
