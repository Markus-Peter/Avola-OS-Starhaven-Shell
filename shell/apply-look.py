# Hands the shell's colours to the programs: terminal, GTK programs, dark or
# light (Firefox and Files follow that), and the mouse pointer.
# Called by the shell with one argument, a JSON object.
import configparser
import json
import os
import subprocess
import sys
from pathlib import Path

import folders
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
run("pkill", "--older", "3", "-USR1", "-x", "kitty")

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
# The older GTK draws its own greys and only follows if told for each part. Firefox reads its colours
# from there: headerbar is its tab bar, menu its menus (with our /etc/firefox/defaults/pref/avola.js).
css3 = css + """@define-color theme_bg_color @window_bg_color;
@define-color theme_fg_color @window_fg_color;
@define-color theme_base_color @view_bg_color;
@define-color theme_text_color @view_fg_color;
window, .background { background-color: @window_bg_color; color: @window_fg_color; }
headerbar, .titlebar { background-image: none; background-color: @headerbar_bg_color; color: @headerbar_fg_color; }
menu, .menu, .context-menu, popover.background { background-color: @popover_bg_color; color: @popover_fg_color; }
entry, textview text, .view { background-image: none; background-color: @view_bg_color; color: @view_fg_color; }
.view:selected, entry selection, textview text selection { background-color: @accent_bg_color; color: @accent_fg_color; }
"""
for version, css in (("gtk-3.0", css3), ("gtk-4.0", css)):
    file = config / version / "gtk.css"
    # A file of your own stays as it is.
    if not file.exists() or file.read_text().startswith(MARK):
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(css)

interface = "org.gnome.desktop.interface"

# Qt programs: a palette for qt6ct. Its order is Qt's list of colour roles.
roles = ["text", "card", "line", "line", "window", "line", "text", "onAccent", "text", "field", "window", "window",
         "accent", "onAccent", "accent", "accent", "card", "window", "card", "text", "text", "accent"]
normal = ", ".join("#ff" + c[r][1:] for r in roles)
faded = ", ".join("#" + ("80" if r == "text" else "ff") + c[r][1:] for r in roles)
qt = config / "qt6ct"
(qt / "colors").mkdir(parents=True, exist_ok=True)
(qt / "colors/avola.conf").write_text(
    f"[ColorScheme]\nactive_colors={normal}\ndisabled_colors={faded}\ninactive_colors={normal}\n")
icon_theme = subprocess.run(["gsettings", "get", interface, "icon-theme"], capture_output=True, text=True,
                            check=False).stdout.strip().strip("'") or "Adwaita"
state = Path(os.environ.get("XDG_STATE_HOME") or home / ".local/state") / "avola"
state.mkdir(parents=True, exist_ok=True)
# Folders in the accent colour. An icon set you chose yourself stays. PTLA-portal's coloured app
# icons lie on top of ours: it only needs to know the new one, and draws again at the end.
folder_icons = ""
ours = lambda name: name in ("", "Adwaita") or name.startswith("avola-folders-")
if ours(icon_theme):
    icons.mkdir(parents=True, exist_ok=True)
    folder_icons = icon_theme = folders.make(icons, c["accent"], look.get("folders") or {})
    run("gsettings", "set", interface, "icon-theme", folder_icons)
elif icon_theme.startswith("Avola-Tinted"):
    try:
        tinted = json.loads((state / "icons.json").read_text())
    except (OSError, ValueError):
        tinted = {}
    if ours(tinted.get("base", "")):
        folder_icons = tinted["base"] = folders.make(icons, c["accent"], look.get("folders") or {})
        (state / "icons.json.new").write_text(json.dumps(tinted))
        (state / "icons.json.new").replace(state / "icons.json")
settings = configparser.RawConfigParser()
settings.optionxform = str
settings.read(qt / "qt6ct.conf")
if not settings.has_section("Appearance"):
    settings.add_section("Appearance")
for key, value in {"color_scheme_path": str(qt / "colors/avola.conf"), "custom_palette": "true", "style": "Fusion",
                   "icon_theme": icon_theme, "standard_dialogs": "xdgdesktopportal"}.items():
    settings.set("Appearance", key, value)
# Without a font qt6ct takes one with no name, and every line gets far too tall.
if not settings.has_section("Fonts"):
    settings["Fonts"] = {"general": '"Noto Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"',
                         "fixed": '"Noto Sans Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"'}
with open(qt / "qt6ct.conf", "w") as file:
    settings.write(file, space_around_delimiters=False)

# SLIDE, PTLA-portal and PLUG read the roundness here.
(state / "bar-buttons").write_text(f"radius={look['roundness']}\n")
light = look["mode"] == "light"
run("gsettings", "set", interface, "color-scheme", "prefer-light" if light else "prefer-dark")
run("gsettings", "set", interface, "gtk-theme", "Adwaita" if light else "Adwaita-dark")

template = Path(look["pointer"])
if template.is_dir():
    icons.mkdir(parents=True, exist_ok=True)
    name = pointer.make(template, icons, look["mode"], c["accent"], c["field"] if not light else c["window"],
                        look["shape"], look["busy"])
    size = str(look["size"])
    run("gsettings", "set", interface, "cursor-theme", name)
    run("gsettings", "set", interface, "cursor-size", size)
    run("hyprctl", "setcursor", name, size)
    # Programs of the older kind (X11, such as Claude Desktop) look here, also while they run.
    # Otherwise they take a black and white pointer in a size of their own.
    (state / "xresources").write_text(f"Xcursor.theme: {name}\nXcursor.size: {size}\n")
    run("xrdb", "-merge", "-nocpp", str(state / "xresources"))

# PTLA-portal draws app icons in the theme's colours, if that is switched on there.
run("ptla", "--retint", "--if-changed", "--accent", c["accent"], "--window", c["window"], "--text", c["text"])
if folder_icons:
    folders.tidy(icons, folder_icons)
