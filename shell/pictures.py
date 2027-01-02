# Background pictures: today's picture from Bing, and a window to pick a file or folder.
#   pictures.py bing          prints the folder of the collection; loads today's picture if it is missing
#   pictures.py pick file     prints the chosen picture, nothing when the window was closed
#   pictures.py pick folder
import json
import os
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

import words

PAGE = "https://www.bing.com"
KINDS = ["*.jpg", "*.jpeg", "*.png", "*.webp"]


def collection():
    try:
        done = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True, check=False).stdout.strip()
    except OSError:
        done = ""
    pictures = Path(done) if done and Path(done) != Path.home() else Path.home() / "Pictures"
    return pictures / "Bing"


def load(address):
    asked = urllib.request.Request(address, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(asked, timeout=30) as answer:
        return answer.read(40_000_000)


def bing():
    folder = collection()
    folder.mkdir(parents=True, exist_ok=True)
    print(folder, flush=True)
    picture = json.loads(load(PAGE + "/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=de-AT"))["images"][0]
    day = picture["startdate"]
    if not re.fullmatch(r"\d{8}", day) or not picture["urlbase"].startswith("/th?id="):
        sys.exit("Bing's answer looks different than expected.")
    date = f"{day[:4]}-{day[4:6]}-{day[6:]}"
    if any(folder.glob(date + "*.jpg")):
        return
    data = load(PAGE + picture["urlbase"] + "_UHD.jpg")
    if data[:3] != b"\xff\xd8\xff":
        sys.exit("Bing did not send a picture.")
    # What it shows becomes part of the name, without the photographer's brackets.
    name = re.sub(r"[^\w ,-]", "", picture.get("copyright", "").split("(")[0]).strip()[:80].rstrip()
    half = folder / ".loading"
    half.write_bytes(data)
    half.rename(folder / (f"{date} {name}".strip() + ".jpg"))


def pick(what):
    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio, GLib
    bus, loop, chosen = Gio.bus_get_sync(Gio.BusType.SESSION), GLib.MainLoop(), []
    token = f"avola{os.getpid()}"
    path = f"/org/freedesktop/portal/desktop/request/{bus.get_unique_name()[1:].replace('.', '_')}/{token}"

    def answered(*signal):
        code, results = signal[5].unpack()
        if code == 0:
            chosen.extend(results.get("uris", []))
        loop.quit()

    bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response", path, None,
                         Gio.DBusSignalFlags.NONE, answered)
    options = {"handle_token": GLib.Variant("s", token)}
    if what == "folder":
        options["directory"] = GLib.Variant("b", True)
    else:
        options["filters"] = GLib.Variant("a(sa(us))", [(words.t("Pictures"), [(0, k) for k in KINDS + [k.upper() for k in KINDS]])])
    title = words.t("Choose a folder with pictures" if what == "folder" else "Choose a picture")
    bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.FileChooser",
                  "OpenFile", GLib.Variant("(ssa{sv})", ("", title, options)), None, Gio.DBusCallFlags.NONE, -1, None)
    loop.run()
    if chosen:
        print(Gio.File.new_for_uri(chosen[0]).get_path())


if __name__ == "__main__":
    try:
        if sys.argv[1] == "bing":
            bing()
        else:
            pick(sys.argv[2])
    except (OSError, ValueError, KeyError, IndexError) as error:
        sys.exit(f"{type(error).__name__}: {error}")
