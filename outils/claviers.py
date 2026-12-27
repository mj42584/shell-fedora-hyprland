#!/usr/bin/env python3
"""Dispositions de clavier que connaît Hyprland (liste de xkeyboard-config), pour la page « Langue » des paramètres.
  claviers.py lister fr   [{"id": "fr", "nom": "Français", "variantes": [{"id": "oss", "nom": "Français (variante)"}]}]
Les noms sont dans la langue donnée quand xkeyboard-config les a traduits, sinon en anglais."""
import gettext
import json
import re
import sys
from pathlib import Path

LISTE = Path("/usr/share/X11/xkb/rules/evdev.lst")


def lister(texte, tr=str):
    """texte : « ! layout » puis « fr  French », « ! variant » puis « oss  fr: French (alt.) »."""
    r, partie = {}, ""
    for ligne in texte.splitlines():
        if ligne.startswith("!"):
            partie = ligne[1:].strip()
            continue
        mots = ligne.split(None, 1)
        if len(mots) < 2:
            continue
        id_, nom = mots[0], mots[1].strip()
        if partie == "layout" and id_ != "custom":   # custom : un fichier à écrire soi-même
            r[id_] = {"id": id_, "nom": tr(nom), "variantes": []}
        elif partie == "variant" and (m := re.match(r"([^:\s]+): (.+)", nom)) and m[1] in r:
            r[m[1]]["variantes"].append({"id": id_, "nom": tr(m[2])})
    return list(r.values())


def test():
    texte = """! model
  pc105           Generic 105-key PC

! layout
  fr              French
  us              English (US)
  custom          A user-defined custom Layout

! variant
  oss             fr: French (alt.)
  euro            us: English (US, euro on 5)
  x               absent: Nowhere

! option
  grp             Switching to another layout
"""
    r = lister(texte, {"French": "Français"}.get)
    assert [(d["id"], [v["id"] for v in d["variantes"]]) for d in r] == [("fr", ["oss"]), ("us", ["euro"])], r
    assert r[0]["nom"] == "Français"
    assert lister(texte)[1]["variantes"][0]["nom"] == "English (US, euro on 5)"
    print("ok")


if __name__ == "__main__":
    if sys.argv[1:] == ["--test"]:
        test()
    elif len(sys.argv) == 3 and sys.argv[1] == "lister":
        tr = gettext.translation("xkeyboard-config", languages=[sys.argv[2]], fallback=True).gettext
        print(json.dumps(lister(LISTE.read_text(encoding="utf-8"), tr), ensure_ascii=False))
    else:
        sys.exit(__doc__)
