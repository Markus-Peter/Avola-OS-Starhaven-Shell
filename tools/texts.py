#!/usr/bin/python3
"""The desktop's texts and their translations.
  texts.py           lists what is missing or too much in shell/lang/*.json (exit 1 if something is)
  texts.py --list    prints every English text, as JSON
Texts come from L.t("...") in the code, from the search words of the Avola menu, and from
shell/lang/more.txt: what helper programs and themes say, one per line."""
import json
import re
import sys
from pathlib import Path

SHELL = Path(__file__).resolve().parent.parent / "shell"
LANGUAGES = ["de", "it", "fr", "es", "pt_BR", "hi", "zh_CN", "ru"]


def plain(text):
    return json.loads('"' + text + '"')


def wanted():
    found = {}
    for file in sorted(SHELL.glob("*.qml")):
        code = file.read_text()
        for m in re.finditer(r'L\.t\("((?:[^"\\]|\\.)*)"', code):
            found.setdefault(plain(m[1]), file.name)
        if file.name == "SystemMenu.qml":
            for line in code.split("\n"):
                m = re.search(r'^\s*\[L\.t\(.*=>.*, "([a-z][^"]*)"(?:, true)?\]', line)
                if m:
                    found.setdefault(m[1], "search words")
    for line in (SHELL / "lang/more.txt").read_text().split("\n"):
        if line and not line.startswith("#"):
            found.setdefault(line.replace("\\n", "\n"), "more.txt")
    return found


texts = wanted()
if "--list" in sys.argv:
    print(json.dumps(texts, ensure_ascii=False, indent=0))
    sys.exit()
bad = 0
for lang in LANGUAGES:
    file = SHELL / f"lang/{lang}.json"
    have = json.loads(file.read_text()) if file.exists() else {}
    missing = [t for t in texts if not have.get(t)]
    extra = [t for t in have if t not in texts]
    gaps = [t for t in texts if have.get(t) and sorted(set(re.findall("%[1-9]", t))) != sorted(set(re.findall("%[1-9]", have[t])))]
    for what, which in (("missing", missing), ("no longer used", extra), ("gaps differ", gaps)):
        if which:
            bad = 1
            print(f"{lang}: {len(which)} {what}: " + " | ".join(t[:60] for t in which[:8]))
print(len(texts), "texts in", len(LANGUAGES), "languages", "- something is wrong" if bad else "- all fine")
sys.exit(bad)
