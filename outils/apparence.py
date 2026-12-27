#!/usr/bin/env python3
"""Thèmes d'icônes et de curseur installés, pour la page « Icônes et curseur » des paramètres.

Usage : apparence.py lister          → {"icones": [{id, nom, apercu}], "curseurs": [...], "actuel": {curseur, taille}}
        apparence.py icones THÈME    → {nom d'icône: fichier}, ce thème puis ceux dont il hérite
        apparence.py --test
Le thème d'icônes de Quickshell est fixé à son lancement : le shell prend donc les fichiers ici (services/Icones.qml).
"""
import configparser
import functools
import json
import os
import struct
import subprocess
import sys
import zlib
from pathlib import Path

DONNEES = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
BASES = [DONNEES / "icons", Path.home() / ".icons"] + [
    Path(d) / "icons" for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d]
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "shell-fedora-hyprland/curseurs"
TAILLE = 64   # assez grand pour le lanceur et le dock, même sur un écran à 200 %
IGNORES = {"actions", "animations", "emotes", "emblems"}
# Une icône de chaque sorte dans l'aperçu : la première qui existe
APERCU = [["folder"], ["firefox", "org.mozilla.firefox", "web-browser"], ["utilities-terminal", "org.gnome.Terminal"],
          ["system-file-manager", "org.gnome.Nautilus"], ["text-x-generic"]]
FORMES = [["default", "left_ptr"], ["pointer", "hand2", "hand1"], ["text", "xterm"], ["wait", "watch"]]


def dossiers(theme):
    return [b / theme for b in BASES if (b / theme).is_dir()]


@functools.cache
def index(theme):
    ini = configparser.ConfigParser(interpolation=None, strict=False)
    ini.optionxform = str
    for d in dossiers(theme):
        try:
            if ini.read(d / "index.theme", encoding="utf-8") and ini.has_section("Icon Theme"):
                return ini
        except (configparser.Error, UnicodeDecodeError):
            pass
    return None


def liste(ini, cle):
    return [x.strip() for x in ini.get("Icon Theme", cle, fallback="").split(",") if x.strip()]


@functools.cache
def icones_du_theme(theme, noms=None):
    """{nom: fichier} : pour chaque nom, le fichier dont la taille est la plus proche de TAILLE."""
    ini = index(theme)
    racines = [str(d) for d in dossiers(theme)]
    meilleurs = {}
    for sous in dict.fromkeys(liste(ini, "Directories") + liste(ini, "ScaledDirectories")):
        if not ini.has_section(sous) or ini.get(sous, "Context", fallback="").lower() in IGNORES:
            continue
        try:
            taille = int(ini.get(sous, "Size", fallback="48")) * int(ini.get(sous, "Scale", fallback="1"))
        except ValueError:
            continue
        # Un dessin vectoriel redimensionnable passe avant tout
        ecart = 0 if ini.get(sous, "Type", fallback="").lower() == "scalable" else 1 + abs(taille - TAILLE)
        for d in racines:
            if noms:
                fichiers = [n + ext for n in noms for ext in (".svg", ".png") if os.path.exists(f"{d}/{sous}/{n}{ext}")]
            else:
                try:
                    fichiers = os.listdir(f"{d}/{sous}")
                except OSError:
                    continue
            for f in fichiers:
                nom, ext = os.path.splitext(f)
                if ext not in (".svg", ".png") or nom.endswith("-symbolic"):
                    continue
                if nom not in meilleurs or ecart < meilleurs[nom][0]:
                    meilleurs[nom] = (ecart, f"{d}/{sous}/{f}")
    return {nom: f for nom, (_, f) in meilleurs.items()}


def icones(theme, noms=None):
    """Le thème, puis ses parents, puis hicolor (les icônes livrées avec les applis). `noms` : seulement celles-là, bien plus vite."""
    if not index(theme):
        return {}
    trouvees, vus = {}, []

    def ajouter(t):
        ini = index(t)
        if t in vus or not ini:
            return
        vus.append(t)
        for nom, f in icones_du_theme(t, noms).items():
            trouvees.setdefault(nom, f)
        for parent in liste(ini, "Inherits"):
            if parent != "hicolor":
                ajouter(parent)

    ajouter(theme)
    ajouter("hicolor")
    return trouvees


def image_curseur(donnees, voulue=48):
    """(largeur, hauteur, pixels RVBA) de la première image d'un fichier Xcursor, à la taille la plus proche."""
    if donnees[:4] != b"Xcur":
        raise ValueError("pas un curseur")
    entete, _, nombre = struct.unpack_from("<3I", donnees, 4)
    images = [e for e in (struct.unpack_from("<3I", donnees, entete + 12 * i) for i in range(nombre)) if e[0] == 0xFFFD0002]
    _, _, position = min(images, key=lambda e: abs(e[1] - voulue))
    taille_entete, _, _, _, l, h = struct.unpack_from("<6I", donnees, position)
    if not (0 < l <= 1024 and 0 < h <= 1024):
        raise ValueError("taille impossible")
    bruts = donnees[position + taille_entete:position + taille_entete + 4 * l * h]
    if len(bruts) != 4 * l * h:
        raise ValueError("fichier coupé")
    rvba = bytearray()
    for i in range(0, len(bruts), 4):
        b, v, r, a = bruts[i:i + 4]   # couleurs prémultipliées par la transparence
        rvba += bytes((min(255, r * 255 // a), min(255, v * 255 // a), min(255, b * 255 // a), a)) if a else b"\0\0\0\0"
    return l, h, bytes(rvba)


def png(l, h, rvba):
    def bloc(nom, d):
        return struct.pack(">I", len(d)) + nom + d + struct.pack(">I", zlib.crc32(nom + d))

    lignes = b"".join(b"\0" + rvba[4 * l * y:4 * l * (y + 1)] for y in range(h))
    return b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">2I5B", l, h, 8, 6, 0, 0, 0)) + bloc(b"IDAT", zlib.compress(lignes)) + bloc(b"IEND", b"")


def apercu_curseur(theme, dossier):
    images = []
    for formes in FORMES:
        source = next((dossier / f for f in formes if (dossier / f).is_file()), None)
        if not source:
            continue
        # La date dans le nom : un thème mis à jour a une nouvelle image
        cible = CACHE / f"{theme}-{formes[0]}-{int(source.stat().st_mtime)}.png"
        if not cible.is_file():
            try:
                image = png(*image_curseur(source.read_bytes()))
            except (OSError, ValueError, struct.error):
                continue
            CACHE.mkdir(parents=True, exist_ok=True)
            cible.write_bytes(image)
        images.append(str(cible))
    return images


def gsettings(cle):
    try:
        return subprocess.run(["gsettings", "get", "org.gnome.desktop.interface", cle], capture_output=True, text=True, timeout=3).stdout.strip().strip("'")
    except (OSError, subprocess.TimeoutExpired):
        return ""


def lister():
    noms = sorted({d.name for b in BASES if b.is_dir() for d in b.iterdir() if d.is_dir()}, key=str.lower)
    r = {"icones": [], "curseurs": []}
    for t in noms:
        ini = index(t)
        nom = ini.get("Icon Theme", "Name", fallback=t) if ini else t
        if ini and t not in ("hicolor", "default") and liste(ini, "Directories") and ini.get("Icon Theme", "Hidden", fallback="false").lower() != "true":
            trouvees = icones(t, tuple(n for c in APERCU for n in c))
            r["icones"].append({"id": t, "nom": nom, "apercu": [f for f in (next((trouvees[n] for n in c if n in trouvees), None) for c in APERCU) if f]})
        curseurs = next((d / "cursors" for d in dossiers(t) if (d / "cursors").is_dir()), None)
        if curseurs and (images := apercu_curseur(t, curseurs)):
            r["curseurs"].append({"id": t, "nom": nom, "apercu": images})
    taille = gsettings("cursor-size")
    r["actuel"] = {"curseur": gsettings("cursor-theme"), "taille": int(taille) if taille.isdigit() else 24}
    return r


def test():
    import tempfile
    global BASES, CACHE
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        BASES, CACHE = [d], d / "cache"

        def theme(nom, parents, fichiers):
            sous = sorted({os.path.dirname(f) for f in fichiers})
            (d / nom).mkdir()
            (d / nom / "index.theme").write_text(f"[Icon Theme]\nName={nom} !\nInherits={parents}\nDirectories={','.join(sous)}\n"
                + "".join(f"[{s}]\nSize={s.split('/')[0]}\nContext={s.split('/')[1]}\n" for s in sous))
            for f in fichiers:
                (d / nom / f).parent.mkdir(parents=True, exist_ok=True)
                (d / nom / f).touch()

        theme("A", "B,hicolor", ["16/apps/x.png", "48/apps/x.png", "48/actions/non.png", "48/apps/y-symbolic.svg"])
        theme("B", "A", ["48/apps/x.png", "48/apps/b.svg"])
        theme("hicolor", "", ["48/apps/b.svg", "48/apps/h.png"])
        # Un curseur de 1 × 2 : rouge à moitié transparent, puis rien
        (d / "A/cursors").mkdir()
        (d / "A/cursors/default").write_bytes(b"Xcur" + struct.pack("<3I", 16, 1, 1) + struct.pack("<3I", 0xFFFD0002, 24, 28)
            + struct.pack("<9I", 36, 0xFFFD0002, 24, 1, 1, 2, 0, 0, 0) + struct.pack("<2I", 0x80800000, 0))
        (d / "A/cursors/text").write_bytes(b"Xcur abime")
        assert {n: str(Path(f).relative_to(d)) for n, f in icones("A").items()} == {
            "x": "A/48/apps/x.png", "b": "B/48/apps/b.svg", "h": "hicolor/48/apps/h.png"}
        assert icones("A", ("b", "absente")) == {"b": str(d / "B/48/apps/b.svg")}
        assert icones("absent") == {}
        assert image_curseur((d / "A/cursors/default").read_bytes()) == (1, 2, b"\xff\0\0\x80\0\0\0\0")
        r = lister()
        assert [t["id"] for t in r["icones"]] == ["A", "B"] and r["icones"][0]["nom"] == "A !"
        assert [(t["id"], len(t["apercu"])) for t in r["curseurs"]] == [("A", 1)]
    print("ok")


if __name__ == "__main__":
    if sys.argv[1:] == ["--test"]:
        test()
    elif sys.argv[1:] == ["lister"]:
        print(json.dumps(lister(), ensure_ascii=False))
    elif len(sys.argv) == 3 and sys.argv[1] == "icones":
        print(json.dumps(icones(sys.argv[2]), ensure_ascii=False))
    else:
        sys.exit(__doc__)
