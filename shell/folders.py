# Folder icons as a line in the accent colour, with a sign for what is inside.
# The drawings are the ones of the KDE system (colour-maker/themekit/folders.py).
# Only folders: every other icon comes from Adwaita.
import hashlib
import shutil

SHAPES = {
    "classic": (["M6 11a4 4 0 0 1 4-4h13l5 5h26a4 4 0 0 1 4 4v28a4 4 0 0 1-4 4H10a4 4 0 0 1-4-4z", "M6 18h22l4-4"], (35, 22)),
    "round": (["M6 15a8 8 0 0 1 8-8h9.5a5 5 0 0 1 3.8 1.8L30 12h20a8 8 0 0 1 8 8v20a8 8 0 0 1-8 8H14a8 8 0 0 1-8-8z"], (34, 21)),
    "wave": (["M6 16a8 8 0 0 1 8-8h11c3 0 4.6 1.2 6 3.2S34 14 37 14h13a8 8 0 0 1 8 8v18a8 8 0 0 1-8 8H14a8 8 0 0 1-8-8z"], (34, 22)),
}
SIGNS = {
    "doc": '<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4M10 12h5M10 16h5"/>',
    "down": '<path d="M12 4v11M7.5 10.5L12 15l4.5-4.5M6 20h12"/>',
    "music": '<path d="M9 18V6l10-2v12"/><circle cx="7" cy="18" r="2.2"/><circle cx="17" cy="16" r="2.2"/>',
    "picture": '<rect x="3.5" y="5" width="17" height="14" rx="2"/><circle cx="9" cy="10" r="1.6"/><path d="M4 17l5-4 4 3 3-3 4 3"/>',
    "video": '<rect x="3" y="6" width="13" height="12" rx="2"/><path d="M16 10.5l5-2.5v8l-5-2.5"/>',
    "desktop": '<rect x="3" y="4" width="18" height="12" rx="1.5"/><path d="M9 20h6M12 16v4"/>',
    "home": '<path d="M4 11l8-6.5 8 6.5M6 9.5V20h12V9.5"/><path d="M10 20v-5h4v5"/>',
    "cloud": '<path d="M7 18.5a4.2 4.2 0 0 1 .3-8.4 5.6 5.6 0 0 1 10.8 1.6 3.4 3.4 0 0 1-.4 6.8z"/><path d="M10.2 14.6L12 12.8l1.8 1.8M12 12.8v4"/>',
    "share": '<circle cx="6" cy="12" r="2.4"/><circle cx="18" cy="6" r="2.4"/><circle cx="18" cy="18" r="2.4"/><path d="M8.2 11l7.6-3.8M8.2 13l7.6 3.8"/>',
    "template": '<rect x="4" y="4" width="16" height="16" rx="2" stroke-dasharray="3 2.5"/><path d="M8 9h8M8 13h5"/>',
    "code": '<path d="M8 7l-5 5 5 5M16 7l5 5-5 5M14 4l-4 16"/>',
    "game": '<rect x="2.5" y="7" width="19" height="11" rx="5"/><path d="M7 11v3M5.5 12.5h3"/><circle cx="16" cy="11.5" r="1"/><circle cx="18" cy="13.5" r="1"/>',
}
NAMES = {
    "folder": "", "inode-directory": "", "folder-open": "", "folder-drag-accept": "",
    "user-home": "home", "folder-home": "home", "user-desktop": "desktop", "folder-desktop": "desktop",
    "folder-documents": "doc", "folder-download": "down", "folder-downloads": "down",
    "folder-music": "music", "folder-sound": "music",
    "folder-pictures": "picture", "folder-images": "picture", "folder-image": "picture",
    "folder-videos": "video", "folder-video": "video", "folder-dropbox": "cloud", "folder-cloud": "cloud",
    "folder-publicshare": "share", "folder-public": "share", "folder-templates": "template",
    "folder-development": "code", "folder-code": "code", "folder-games": "game",
}
INDEX = """[Icon Theme]
Name=Avola folders
Inherits=Adwaita,hicolor
Directories=places/small,places/scalable

[places/small]
Size=16
MinSize=8
MaxSize=24
Context=Places
Type=Scalable

[places/scalable]
Size=64
MinSize=25
MaxSize=512
Context=Places
Type=Scalable
"""


def draw(shape, line, sign, colour, small):
    paths, (x, y) = SHAPES[shape]
    pen = f'fill="none" stroke="{colour}" stroke-linecap="round" stroke-linejoin="round"'
    out = "".join(f'<path d="{d}" {pen} stroke-width="{line + (.8 if small else 0):g}"/>' for d in paths)
    if sign and not small:
        out += f'<g transform="translate({x} {y}) scale(.92)" {pen} stroke-width="1.8">{SIGNS[sign]}</g>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 -3 64 64">{out}</svg>\n'


def make(icons, colour, style):
    """Draws the set for this colour and returns its name. A new name makes open programs take it at once."""
    shape = style.get("shape") if style.get("shape") in SHAPES else "classic"
    line = float(style.get("line", 2.6))
    name = "avola-folders-" + hashlib.sha1(f"1|{shape}|{line}|{colour}".encode()).hexdigest()[:8]
    final = icons / name
    if not (final / "index.theme").is_file():
        work = icons / f".{name}.new"
        shutil.rmtree(work, ignore_errors=True)
        for part, small in (("small", True), ("scalable", False)):
            (work / "places" / part).mkdir(parents=True)
            for icon, sign in NAMES.items():
                (work / "places" / part / f"{icon}.svg").write_text(draw(shape, line, sign, colour, small))
        (work / "index.theme").write_text(INDEX)
        shutil.rmtree(final, ignore_errors=True)
        work.rename(final)
    return name


def tidy(icons, name):
    for old in icons.glob("avola-folders-*"):
        if old.name != name:
            shutil.rmtree(old, ignore_errors=True)
