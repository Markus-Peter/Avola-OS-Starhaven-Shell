# What the "System" page shows and changes for the person who is logged in.
# Prints JSON. Changes for the whole computer go through /usr/libexec/avola-admin.
import grp
import json
import os
import platform
import pwd
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
AUTOSTART = CONFIG / "autostart"
RULES = Path("/usr/share/X11/xkb/rules/base.lst")

# kind -> the types it opens, the first one decides which programs fit
KINDS = {
    "Browser": ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"],
    "Mail": ["x-scheme-handler/mailto"],
    "Files": ["inode/directory"],
    "Text": ["text/plain"],
    "Pictures": ["image/png", "image/jpeg", "image/webp", "image/gif", "image/svg+xml", "image/bmp", "image/tiff"],
    "Music": ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4"],
    "Video": ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"],
    "PDF": ["application/pdf"],
}


def out(*command):
    done = subprocess.run(command, capture_output=True, text=True, check=False)
    return done.stdout.strip()


def gio():
    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio
    return Gio


def time():
    show = dict(line.split("=", 1) for line in out("timedatectl", "show").splitlines() if "=" in line)
    return {"zone": show.get("Timezone", ""), "auto": show.get("NTP") == "yes",
            "zones": out("timedatectl", "list-timezones").split()}


def offsets(*zones):
    """How many minutes each time zone is ahead of UTC now, "" is this computer."""
    from datetime import datetime, timezone
    from zoneinfo import ZoneInfo
    now, found = datetime.now(timezone.utc), {}
    found[""] = int(now.astimezone().utcoffset().total_seconds() // 60)
    for zone in zones:
        try:
            found[zone] = int(now.astimezone(ZoneInfo(zone)).utcoffset().total_seconds() // 60)
        except (OSError, ValueError, KeyError):
            continue
    return {"zone": os.path.realpath("/etc/localtime").split("/zoneinfo/")[-1], "offsets": found}


def users():
    try:
        wheel = set(grp.getgrnam("wheel").gr_mem)
    except KeyError:
        wheel = set()
    return [{"login": u.pw_name, "name": u.pw_gecos.split(",")[0] or u.pw_name, "admin": u.pw_name in wheel,
             "me": u.pw_uid == os.getuid()} for u in pwd.getpwall() if 1000 <= u.pw_uid < 60000]


def keyboards():
    found, part = [], ""
    for line in RULES.read_text().splitlines():
        if line.startswith("!"):
            part = line[1:].strip()
        elif part == "layout" and line.strip():
            code, name = line.split(None, 1)
            if code != "custom":
                found.append([code, name])
        elif part == "variant" and ":" in line:
            variant, rest = line.split(None, 1)
            code, name = rest.split(":", 1)
            found.append([f"{code.strip()}:{variant}", name.strip()])
    return sorted(found, key=lambda f: f[1])


LANGUAGE = CONFIG / "avola/language"     # /usr/libexec/avola-desktop reads it at the login
FORMATS = ["LC_TIME", "LC_NUMERIC", "LC_MONETARY", "LC_MEASUREMENT", "LC_PAPER", "LC_ADDRESS", "LC_TELEPHONE", "LC_NAME"]


def locales():
    return sorted({line.split(".")[0] for line in out("locale", "-a").splitlines()
                   if re.fullmatch(r"[a-z]{2,3}_[A-Z]{2}\.utf-?8", line, re.I)})


def languages():
    every = []
    for code in locales():
        done = subprocess.run(["locale", "territory", "language"], capture_output=True, text=True, check=False,
                              env={"PATH": "/usr/bin", "LC_ALL": code + ".UTF-8"})
        country, language = (done.stdout.split("\n") + ["", ""])[:2]
        if country and language:
            every.append([code, country, language])
    try:
        own = dict(line.split("=", 1) for line in LANGUAGE.read_text().splitlines() if "=" in line)
    except OSError:
        own = {}
    lang = (own.get("LANG") or os.environ.get("LANG") or "en_US").split(".")[0]
    return {"all": sorted(every, key=lambda e: e[1:]), "lang": lang, "formats": own.get("LC_TIME", "").split(".")[0]}


def language_set(lang, formats):
    known = locales()
    if lang not in known or formats and formats not in known:
        return {"ok": False}
    LANGUAGE.parent.mkdir(parents=True, exist_ok=True)
    lines = [f"LANG={lang}.UTF-8"] + [f"{name}={formats}.UTF-8" for name in FORMATS if formats]
    LANGUAGE.write_text("\n".join(lines) + "\n")
    # Flatpaks load their translations by this entry.
    subprocess.run(["busctl", "call", "org.freedesktop.Accounts", f"/org/freedesktop/Accounts/User{os.getuid()}",
                    "org.freedesktop.Accounts.User", "SetLanguage", "s", lang + ".UTF-8"], capture_output=True, check=False)
    return {"ok": True}


def terminals(Gio):
    return [a for a in Gio.AppInfo.get_all() if "TerminalEmulator" in (a.get_categories() or "").split(";")]


def programs():
    Gio = gio()
    result = []
    for kind, types in KINDS.items():
        now = Gio.AppInfo.get_default_for_type(types[0], False)
        fits = {a.get_id(): a.get_display_name() for a in Gio.AppInfo.get_all_for_type(types[0]) if a.get_id()}
        result.append({"kind": kind, "now": now.get_id() if now else "", "fits": sorted(fits.items(), key=lambda f: f[1].lower())})
    now = out("xdg-terminal-exec", "--print-id").split(":")[0]
    fits = {a.get_id(): a.get_display_name() for a in terminals(Gio)}
    result.insert(3, {"kind": "Terminal", "now": now, "fits": sorted(fits.items(), key=lambda f: f[1].lower())})
    return result


def program(kind, wanted):
    Gio = gio()
    if kind == "Terminal":
        if wanted not in [a.get_id() for a in terminals(Gio)]:
            sys.exit("This is not a terminal.")
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / "xdg-terminals.list").write_text(wanted + "\n")
        return programs()
    types = KINDS[kind]
    app = next((a for a in Gio.AppInfo.get_all_for_type(types[0]) if a.get_id() == wanted), None)
    if not app:
        sys.exit("This program is not installed any more.")
    can = app.get_supported_types() or []
    for t in types:
        if t == types[0] or t in can:
            app.set_as_default_for_type(t)
    return programs()


def entry(path):
    """The lines of [Desktop Entry] as a dictionary."""
    values, inside = {}, False
    for line in path.read_text(errors="replace").splitlines():
        if line.startswith("["):
            inside = line.strip() == "[Desktop Entry]"
        elif inside and "=" in line:
            key, value = line.split("=", 1)
            values.setdefault(key.strip(), value.strip())
    return values


def starts():
    found = []
    for path in sorted(AUTOSTART.glob("*.desktop")):
        e = entry(path)
        on = e.get("Hidden", "").lower() != "true" and e.get("X-GNOME-Autostart-enabled", "").lower() != "false"
        found.append({"file": path.name, "name": e.get("Name", path.stem), "on": on})
    return found


def own_start(name):
    if "/" in name or not name.endswith(".desktop"):
        sys.exit("Not an entry of this list.")
    return AUTOSTART / name


def start_set(name, on):
    path = own_start(name)
    lines, inside, result = path.read_text(errors="replace").splitlines(), False, []
    for line in lines:
        if line.startswith("["):
            inside = line.strip() == "[Desktop Entry]"
            result.append(line)
            if inside:
                result.append("X-GNOME-Autostart-enabled=" + ("true" if on == "on" else "false"))
            continue
        if inside and re.match(r"(Hidden|X-GNOME-Autostart-enabled)\s*=", line):
            continue
        result.append(line)
    path.write_text("\n".join(result) + "\n")
    return starts()


def start_add(ident):
    Gio = gio()
    source = next((a.get_filename() for a in Gio.AppInfo.get_all() if a.get_id() == ident + ".desktop"), None)
    if not source:
        sys.exit("This program was not found.")
    AUTOSTART.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, AUTOSTART / (ident + ".desktop"))
    return start_set(ident + ".desktop", "on")


def start_remove(name):
    own_start(name).unlink(missing_ok=True)
    return starts()


def secure_boot():
    """Does this computer know the key of our drivers? "ask" offers to tell it."""
    cert = "/usr/share/avola/keys/avola-mok.der"
    if "enabled" not in out("mokutil", "--sb-state"):
        return "off", False
    if "already enrolled" in out("mokutil", "--test-key", cert):
        return "on, Avola's drivers are trusted", False
    # Who waits is only told to root; that somebody waits can be seen.
    if any(Path("/sys/firmware/efi/efivars").glob("MokNew-*")):
        return "on, the driver key waits for the blue screen at the next start", True
    return "on, but Avola's drivers are not trusted yet", True


def about():
    system = platform.freedesktop_os_release()
    cpu = next((line.split(":", 1)[1].strip() for line in open("/proc/cpuinfo") if line.startswith("model name")), "unknown")
    memory = next(int(line.split()[1]) for line in open("/proc/meminfo") if line.startswith("MemTotal")) / 1048576
    graphics = [re.sub(r"^.*?: ", "", line) for line in out("lspci").splitlines()
                if re.search(r"VGA|3D controller|Display controller", line)]
    disk = shutil.disk_usage(HOME)
    secure, ask = secure_boot()
    return {"host": platform.node(), "ask": ask, "rows": [
        ["System", system.get("PRETTY_NAME", "")], ["Kernel", platform.release()], ["Processor", cpu],
        ["Memory", f"{memory:.0f} GB"], ["Graphics", ", ".join(graphics) or "unknown"],
        ["Disk", f"{disk.free / 1e9:.0f} GB free of {disk.total / 1e9:.0f} GB"],
        ["Secure Boot", secure]]}


def ai_memory():
    """What the graphics chip may take of the memory, in GB; 0 as total: nothing to choose here."""
    total = next(int(line.split()[1]) for line in open("/proc/meminfo") if line.startswith("MemTotal")) / 1048576
    nothing = {"total": 0, "now": 0, "auto": 0, "set": 0, "restart": False}
    if total < 20 or subprocess.run(["avola-gpu-memory", "detect"], capture_output=True, check=False).returncode:
        return nothing
    def pages(path, pattern):
        try:
            found = re.search(pattern, Path(path).read_text(), re.M)
            return int(found[1]) if found else 0
        except OSError:
            return 0
    half = total / 2
    auto = out("avola-gpu-memory", "auto", "--dry-run").strip()
    now = pages("/sys/module/ttm/parameters/pages_limit", r"^(\d+)$") / 262144
    chosen = pages("/etc/avola/gpu-memory.conf", r"^pages_limit=(\d+)$") / 262144
    after = chosen or half
    return {"total": int(total), "now": round(now), "auto": round(int(auto) / 262144 if auto.isdigit() else half),
            "set": round(chosen), "restart": now > 0 and abs(now - after) > 1}


ACTIONS = {"ai-memory": ai_memory, "time": time, "offsets": offsets, "users": users, "keyboards": keyboards, "languages": languages, "language-set": language_set, "programs": programs, "program": program,
           "starts": starts, "start-set": start_set, "start-add": start_add, "start-remove": start_remove, "about": about}
if __name__ == "__main__":
    print(json.dumps(ACTIONS[sys.argv[1]](*sys.argv[2:])))
