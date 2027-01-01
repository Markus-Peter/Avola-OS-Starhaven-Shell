#!/usr/bin/python3
"""The desktop's word book for the helper programs: words.py "Text with %1" value ... prints it
in the person's language (see L.qml, which does the same for the desktop)."""
import json
import os
import re
import sys
from pathlib import Path

KNOWN = ["de", "it", "fr", "es", "pt_BR", "hi", "zh_CN", "ru"]


def language():
    wanted = next((os.environ[n] for n in ("AVOLA_LANG", "LC_ALL", "LANGUAGE", "LC_MESSAGES", "LANG") if os.environ.get(n)), "")
    code = re.split(r"[:.@]", wanted)[0]
    if code in KNOWN:
        return code
    return next((k for k in KNOWN if k.split("_")[0] == code.split("_")[0]), "en")


def t(text, *values):
    try:
        words = json.loads((Path(__file__).resolve().parent / "lang" / (language() + ".json")).read_text())
    except (OSError, ValueError):
        words = {}
    return re.sub(r"%([1-9])", lambda m: values[int(m[1]) - 1] if int(m[1]) <= len(values) else m[0], words.get(text) or text)


if __name__ == "__main__":
    print(t(*sys.argv[1:]))
