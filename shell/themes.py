# Themes: what is here, what our list offers, loading and removing. Answers in JSON.
#   themes.py list [refresh]   themes.py install <id>   themes.py remove <id>
# A loaded theme lies in ~/.local/share/avola/themes/<id>. It is only pictures, sounds and
# colour lists; files of any other kind are refused.
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
import urllib.request
from pathlib import Path

REPO = "https://raw.githubusercontent.com/Markus-Peter/Avola-Starhaven-Themes/main/"
FILES = "https://github.com/Markus-Peter/Avola-Starhaven-Themes/releases/download/"
LIST = os.environ.get("AVOLA_THEME_LIST") or REPO + "index.json"
TRYING = "AVOLA_THEME_LIST" in os.environ      # the image's test brings its own list
SHIPPED = Path("/usr/share/avola/themes")
HOME = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "avola/themes"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "avola/themes.json"
# From the day we have a key for themes, the list must be signed with it.
SIGNERS = Path("/usr/share/avola/keys/theme-signers")
ID = re.compile(r"[a-z0-9][a-z0-9-]{0,40}")
KINDS = {".json", ".jpg", ".png", ".webp", ".bin", ".oga", ".theme"}
MOST = 400 * 1024 * 1024


class Trouble(Exception):
    pass


def number(version):
    return [int(x) for x in re.findall(r"\d+", str(version))]


def read(folder):
    try:
        t = json.loads((folder / "theme.json").read_text())
        kinds = t["style"]["wallpapers"]["kinds"]
        if t["id"] != folder.name or not kinds or not t["colours"]["surfaces"] or not t["colours"]["accents"]:
            return None
        return {"id": t["id"], "name": str(t["name"]), "version": str(t["version"]), "description": str(t.get("description", "")),
                "preview": str(folder / "preview.jpg") if (folder / "preview.jpg").is_file() else ""}
    except (OSError, ValueError, KeyError, TypeError):
        return None


def fetch(url, most):
    if not (url.startswith("https://") or TRYING):
        raise Trouble("The address is not safe.")
    request = urllib.request.Request(url, headers={"User-Agent": "avola-themes"})
    with urllib.request.urlopen(request, timeout=30) as answer:
        data = answer.read(most + 1)
    if len(data) > most:
        raise Trouble("The file is bigger than announced.")
    return data


def offers(refresh):
    old = None
    if CACHE.is_file():
        old = json.loads(CACHE.read_text())
        if not refresh and time.time() - CACHE.stat().st_mtime < 86400:
            return old
    data = fetch(LIST, 1 << 20)
    if SIGNERS.is_file():
        with tempfile.TemporaryDirectory() as work:
            Path(work, "sig").write_bytes(fetch(LIST + ".sig", 1 << 16))
            check = subprocess.run(["ssh-keygen", "-Y", "verify", "-f", str(SIGNERS), "-I", "themes@avola", "-n", "avola-theme",
                                    "-s", str(Path(work, "sig"))], input=data, capture_output=True, check=False)
        if check.returncode != 0:
            raise Trouble("The list is not signed by Avola.")
    found = json.loads(data)
    if found.get("format") != "starhaven-themes-1":
        raise Trouble("The list is newer than this system. Update the system first.")
    found = [t for t in found["themes"] if ID.fullmatch(str(t.get("id", "")))]
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    CACHE.write_text(json.dumps(found))
    return found


def everything(refresh):
    out, trouble = {}, ""
    for root in (SHIPPED, HOME):
        for folder in sorted(root.iterdir()) if root.is_dir() else []:
            t = read(folder)
            if t and (t["id"] not in out or number(t["version"]) > number(out[t["id"]]["version"])):
                out[t["id"]] = t | {"here": True, "loaded": root == HOME, "shipped": (SHIPPED / t["id"]).is_dir(), "newer": ""}
    try:
        for o in offers(refresh):
            here = out.get(o["id"])
            if not o.get("package"):
                continue
            if here:
                if number(o["version"]) > number(here["version"]):
                    here["newer"] = o["version"]
                    here["bytes"] = int(o["bytes"])
            else:
                out[o["id"]] = {"id": o["id"], "name": str(o["name"]), "version": str(o["version"]), "description": str(o.get("description", "")),
                                "bytes": int(o["bytes"]), "preview": "", "here": False, "loaded": False, "shipped": False, "newer": ""}
    except Trouble as e:
        trouble = str(e)
    except (OSError, ValueError, KeyError, TypeError):
        trouble = "The list could not be loaded. Is there an internet connection?"
    # Supernova is the usual one, then by name.
    return {"themes": sorted(out.values(), key=lambda t: (not t["here"], t["id"] != "supernova", t["name"])), "trouble": trouble}


def install(name):
    offer = next((t for t in offers(True) if t["id"] == name and t.get("package")), None)
    if not offer:
        raise Trouble("This theme is not in the list.")
    if not (str(offer["package"]).startswith(FILES) or TRYING):
        raise Trouble("The theme does not come from Avola's own place.")
    data = fetch(offer["package"], int(offer["bytes"]))
    if hashlib.sha256(data).hexdigest() != offer["sha256"]:
        raise Trouble("The file does not match its checksum. Nothing was changed.")
    HOME.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=HOME, prefix=".new-") as work:
        pack = Path(work, "pack")
        pack.write_bytes(data)
        with tarfile.open(pack) as tar:
            members = tar.getmembers()
            for m in members:
                parts = m.name.split("/")
                if parts[0] != name or ".." in parts or not (m.isdir() or m.isfile()) or (m.isfile() and Path(m.name).suffix not in KINDS):
                    raise Trouble("The theme holds a file that does not belong there: " + m.name)
            if sum(m.size for m in members) > MOST:
                raise Trouble("The theme is too big.")
            tar.extractall(Path(work, "out"), filter="data")
        new = Path(work, "out", name)
        t = read(new)
        if not t or t["version"] != offer["version"]:
            raise Trouble("The theme is not complete.")
        old = HOME / name
        if old.exists():
            old.rename(Path(work, "old"))
        new.rename(old)


def remove(name):
    if not ID.fullmatch(name) or not (HOME / name).is_dir():
        raise Trouble("This theme was not loaded.")
    shutil.rmtree(HOME / name)


def main(args):
    if args[:1] == ["install"] and len(args) == 2:
        install(args[1])
    elif args[:1] == ["remove"] and len(args) == 2:
        remove(args[1])
    elif args[:1] != ["list"]:
        raise Trouble("list, install or remove")
    print(json.dumps(everything(args[1:] == ["refresh"])))


try:
    main(sys.argv[1:])
except Trouble as e:
    sys.exit(str(e))
except (OSError, ValueError, KeyError, tarfile.TarError) as e:
    sys.exit("That did not work: " + str(e))
