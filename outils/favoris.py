#!/usr/bin/env python3
"""Favoris web de Firefox et de Chrome / Chromium, pour le lanceur (modules/lanceur/sources/Favoris.qml).

Sortie JSON : [{"nom", "url", "navigateur"}]. Lecture seule ; « --test » vérifie le script.
"""
import json
import os
import shutil
import sqlite3
import sys
import tempfile
from pathlib import Path

FIREFOX = [".mozilla/firefox", ".config/mozilla/firefox", ".var/app/org.mozilla.firefox/.mozilla/firefox",
           ".var/app/org.mozilla.firefox/config/mozilla/firefox"]
CHROME = [(".config/google-chrome", "Chrome"), (".config/chromium", "Chromium"),
          (".var/app/com.google.Chrome/config/google-chrome", "Chrome"),
          (".var/app/org.chromium.Chromium/config/chromium", "Chromium")]
# Le second : les favoris rangés dans le compte Google
FICHIERS = ("Bookmarks", "AccountBookmarks")


def firefox(base):
    # Firefox verrouille sa base pendant qu'il tourne : on lit une copie (avec son journal, où sont les derniers favoris)
    with tempfile.TemporaryDirectory() as tmp:
        for nom in ("places.sqlite", "places.sqlite-wal"):
            if (base.parent / nom).exists():
                shutil.copyfile(base.parent / nom, Path(tmp, nom))
        c = sqlite3.connect(Path(tmp, "places.sqlite"))
        try:
            return c.execute("SELECT b.title, p.url FROM moz_bookmarks b JOIN moz_places p ON p.id = b.fk "
                             "WHERE b.type = 1 AND b.title IS NOT NULL").fetchall()
        finally:
            c.close()


def chrome(fichier):
    r = []
    pile = list(json.loads(fichier.read_text(encoding="utf-8")).get("roots", {}).values())
    while pile:
        n = pile.pop(0)
        if not isinstance(n, dict):
            continue
        if n.get("type") == "url":
            r.append((n.get("name"), n.get("url", "")))
        pile[:0] = n.get("children", [])
    return r


def tous(maison):
    sources = [(f, firefox, "Firefox") for d in FIREFOX for f in sorted(Path(maison, d).glob("*/places.sqlite"))]
    sources += [(f, chrome, nom) for d, nom in CHROME for n in FICHIERS for f in sorted(Path(maison, d).glob(f"*/{n}"))]
    r, vus = [], set()
    for fichier, lire, navigateur in sources:
        try:
            favoris = lire(fichier)
        except (OSError, ValueError, sqlite3.Error) as e:
            print(f"{fichier} : {e}", file=sys.stderr)
            continue
        for nom, url in favoris:
            # Ni « place: » (dossiers intelligents) ni « javascript: »
            if url.startswith(("http://", "https://")) and url not in vus:
                vus.add(url)
                r.append({"nom": nom or url, "url": url, "navigateur": navigateur})
    return r


def test():
    with tempfile.TemporaryDirectory() as m:
        p = Path(m, FIREFOX[0], "abc.default")
        p.mkdir(parents=True)
        c = sqlite3.connect(p / "places.sqlite")
        c.execute("PRAGMA journal_mode = WAL")
        c.executescript("CREATE TABLE moz_places (id, url); CREATE TABLE moz_bookmarks (type, fk, title);"
                        "INSERT INTO moz_places VALUES (1, 'https://a.fr/'), (2, 'place:sort=8');"
                        "INSERT INTO moz_bookmarks VALUES (1, 1, 'A'), (1, 1, NULL), (1, 2, 'Récents'), (2, NULL, 'Dossier');")
        g = Path(m, CHROME[0][0], "Default")
        g.mkdir(parents=True)
        (g / "Bookmarks").write_text(json.dumps({"roots": {"bookmark_bar": {"type": "folder", "children": [
            {"type": "url", "name": "Double", "url": "https://a.fr/"},
            {"type": "folder", "children": [{"type": "url", "name": "B", "url": "https://b.fr/"}]},
            {"type": "url", "name": "js", "url": "javascript:x"}]}, "sync": "x"}}))
        (g / "AccountBookmarks").write_text(json.dumps({"roots": {"other": {"type": "folder", "children": [
            {"type": "url", "name": "C", "url": "https://c.fr/"}]}}}))
        # La base reste ouverte, comme quand Firefox tourne
        attendu = [("A", "https://a.fr/", "Firefox"), ("B", "https://b.fr/", "Chrome"), ("C", "https://c.fr/", "Chrome")]
        assert [tuple(f.values()) for f in tous(m)] == attendu, tous(m)
        c.close()
    print("ok")


if __name__ == "__main__":
    if sys.argv[1:] == ["--test"]:
        test()
    else:
        json.dump(tous(os.environ["HOME"]), sys.stdout, ensure_ascii=False)
