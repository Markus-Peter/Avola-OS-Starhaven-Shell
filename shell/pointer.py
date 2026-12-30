# The mouse pointer in the theme's colours, made from the theme's template:
# each pixel holds weights (contrast line, body, accent, alpha), not colours.
import array
import hashlib
import json
import os
import shutil
import struct
import zlib
from pathlib import Path


def rgb(h):
    h = h.lstrip("#")[-6:]
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def paint(raw, colours):
    source = array.array("I")
    source.frombytes(raw)
    out = array.array("I", bytes(len(raw)))
    cache = {0: 0}
    (cr, cg, cb), (br, bg, bb), (ar, ag, ab), (tr, tg, tb) = colours
    for i, v in enumerate(source):
        o = cache.get(v)
        if o is None:
            w0, w1, w2, a = v & 255, (v >> 8) & 255, (v >> 16) & 255, v >> 24
            wt = max(0, a - w0 - w1 - w2)
            r = min(a, (cr * w0 + br * w1 + ar * w2 + tr * wt + 127) // 255)
            g = min(a, (cg * w0 + bg * w1 + ag * w2 + tg * wt + 127) // 255)
            b = min(a, (cb * w0 + bb * w1 + ab * w2 + tb * wt + 127) // 255)
            o = cache[v] = b | (g << 8) | (r << 16) | (a << 24)
        out[i] = o
    return out.tobytes()


def xcursor(images):
    position = 16 + 12 * len(images)
    toc, chunks = [], []
    for size, pixels, x, y, delay in images:
        chunk = struct.pack("<9I", 36, 0xfffd0002, size, 1, size, size, x, y, delay) + pixels
        toc.append(struct.pack("<3I", 0xfffd0002, size, position))
        position += len(chunk)
        chunks.append(chunk)
    return struct.pack("<4s3I", b"Xcur", 16, 0x10000, len(images)) + b"".join(toc) + b"".join(chunks)


def make(template, icons, mode, accent, body, shape, busy):
    spec = json.loads((template / "pointers.json").read_text())
    shape = shape if shape in spec["shapes"] else spec["default"]["shape"]
    busy = busy if busy in spec["busy"] else spec["default"]["busy"]
    colours = (rgb(spec["contrast"][mode]), rgb(body), rgb(accent), rgb(spec["track"][mode]))
    key = f"3|{spec['theme']}|{mode}|{accent}|{body}|{shape}|{busy}"
    name = "avola-cursor-" + hashlib.sha1(key.encode()).hexdigest()[:8]
    final = icons / name
    if not (final / "index.theme").is_file():
        blob = zlib.decompress((template / "pointers.bin").read_bytes())
        work = icons / f".{name}.new"
        shutil.rmtree(work, ignore_errors=True)
        (work / "cursors").mkdir(parents=True)
        for pointer, p in spec["pointers"].items():
            v = p["variants"]
            images = v.get("-") or v.get(shape) or v.get(busy) or v.get(f"{shape}+{busy}")
            frames = [(px, paint(blob[at:at + px * px * 4], colours), x, y, delay) for px, x, y, delay, at in images]
            (work / "cursors" / pointer).write_bytes(xcursor(frames))
            for alias in p["aliases"]:
                os.symlink(pointer, work / "cursors" / alias)
        # No Inherits: Hyprland loads the folders in alphabetical order and the first
        # one wins, so /usr/share/icons/Adwaita would beat /var/home.
        (work / "index.theme").write_text(f"[Icon Theme]\nName={spec['name']} ({mode})\n")
        shutil.rmtree(final, ignore_errors=True)
        work.rename(final)
    # "supernova-cursor-": the name before there were more themes
    for old in [*icons.glob("avola-cursor-*"), *icons.glob("supernova-cursor-*")]:
        if old.name != name:
            shutil.rmtree(old, ignore_errors=True)
    return name
