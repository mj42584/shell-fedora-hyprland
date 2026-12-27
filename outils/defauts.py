#!/usr/bin/env python3
"""Logiciels par défaut, comme la page « Applications par défaut » de GNOME : les mêmes réglages (mimeapps.list, par `gio mime`).
  defauts.py lister            {"actuels": {"web": id}, "applis": {"web": [ids]}, "terminaux": [{"id", "commande"}]}
  defauts.py choisir web ID    l'appli devient celle par défaut pour tous les types de cette sorte qu'elle sait ouvrir
  defauts.py lancer terminal   ouvre l'appli par défaut de cette sorte, ou le terminal du shell, pour un raccourci de hyprland.lua (sans passer par qs)
Les ids sont ceux des fichiers .desktop, sans l'extension."""
import json
import os
import shlex
import shutil
import subprocess
import sys
from fnmatch import fnmatchcase
from pathlib import Path

# Sorte : le type qui dit quelles applis conviennent, puis les autres types qu'elle emporte
SORTES = {
    "web": ("x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"),
    "courriel": ("x-scheme-handler/mailto",),
    "agenda": ("text/calendar",),
    "fichiers": ("inode/directory",),
    "photos": ("image/jpeg", "image/*"),
    "musique": ("audio/mpeg", "audio/*"),
    "videos": ("video/mp4", "video/*"),
    "pdf": ("application/pdf",),
    "texte": ("text/plain",),
}
# Ce qui précède une commande à lancer : la clé X-TerminalArgExec du .desktop, sinon -e, sauf pour ceux-ci
AVANT_COMMANDE = {"ptyxis": "--", "gnome-terminal": "--"}


def dossiers():
    maison = os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share"
    return [Path(d) / "applications" for d in [maison, *(os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")] if d]


def entrees():
    """{id: clés de [Desktop Entry]} des applis, cachées comprises ; le premier dossier gagne, même pour en cacher une."""
    r = {}
    for d in dossiers():
        for f in sorted(d.rglob("*.desktop")):
            nom = str(f.relative_to(d)).replace("/", "-").removesuffix(".desktop")
            if nom in r:
                continue
            r[nom], section = {}, ""
            try:
                texte = f.read_text(errors="replace")
            except OSError:
                continue
            for ligne in texte.splitlines():
                if ligne.startswith("["):
                    section = ligne.strip()
                elif section == "[Desktop Entry]" and "=" in ligne:
                    cle, valeur = ligne.split("=", 1)
                    r[nom][cle.strip()] = valeur.strip()
    return r


def liste(entree, cle):
    return [x for x in entree.get(cle, "").split(";") if x]


def gio(*args):
    return subprocess.run(["gio", "mime", *args], capture_output=True, text=True, errors="replace", env={**os.environ, "LC_ALL": "C"})


def actuel(type_mime):
    # « Default application for "text/html": firefox.desktop », sans les deux-points s'il n'y en a pas
    ligne = gio(type_mime).stdout.partition("\n")[0]
    return ligne.rpartition(": ")[2].removesuffix(".desktop") if ": " in ligne else ""


def executable(entree):
    """Les mots de Exec, sans %U et les autres ; [] s'il est illisible."""
    try:
        return [m for m in shlex.split(entree.get("Exec", "")) if not (len(m) == 2 and m[0] == "%")]
    except ValueError:
        return []


def commande(entree):
    """La ligne à mettre devant une commande pour la lancer dans ce terminal, ou None."""
    mots = executable(entree)
    if not mots:
        return None
    avant = entree.get("X-TerminalArgExec", AVANT_COMMANDE.get(os.path.basename(mots[0]), "-e"))
    return mots + ([avant] if avant else [])


def lister():
    toutes = entrees()
    applis = {i: e for i, e in toutes.items() if e.get("Type") == "Application" and "true" not in (e.get("NoDisplay"), e.get("Hidden"))}
    r = {"actuels": {}, "applis": {}, "terminaux": []}
    for sorte, types in SORTES.items():
        a = actuel(types[0])
        if a and a not in applis:
            # Chrome a deux .desktop, et le système prend parfois le caché : on montre le visible qui lance la même commande
            a = next((i for i, e in applis.items() if types[0] in liste(e, "MimeType") and e.get("Exec") == toutes.get(a, {}).get("Exec")), a)
        r["actuels"][sorte] = a
        r["applis"][sorte] = [i for i, e in applis.items() if types[0] in liste(e, "MimeType") or i == a]
    for i, e in applis.items():
        if "TerminalEmulator" in liste(e, "Categories") and (c := commande(e)):
            r["terminaux"].append({"id": i, "commande": c})
    return r


def choisir(sorte, appli):
    for t in liste(entrees()[appli], "MimeType"):
        if any(fnmatchcase(t, motif) for motif in SORTES[sorte]):
            p = gio(t, appli + ".desktop")
            if p.returncode:
                sys.exit(p.stderr.strip() or f"gio mime {t} a échoué")


def terminal():
    """Celui du shell (config.json), sinon le premier installé ; prêt à recevoir une commande."""
    try:
        dossier = os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config"
        c = json.loads((Path(dossier) / "shell-fedora-hyprland/config.json").read_text())["terminal"]
        if shutil.which(c[0]):
            return c
    except (OSError, ValueError, KeyError, IndexError, TypeError):
        pass
    return next((t["commande"] for t in lister()["terminaux"] if shutil.which(t["commande"][0])), [])


def a_lancer(sorte):
    if sorte == "terminal":
        c = terminal()
        return c[:-1] if c and c[-1] in ("--", "-e") else c
    entree = entrees().get(actuel(SORTES[sorte][0]), {})
    return (terminal() if entree.get("Terminal") == "true" else []) + executable(entree)


def test():
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        os.environ.update(HOME=d, XDG_DATA_HOME=d + "/perso", XDG_DATA_DIRS=d + "/systeme", XDG_CONFIG_HOME=d + "/config")
        os.environ.pop("XDG_CURRENT_DESKTOP", None)
        os.mkdir(d + "/config")

        def appli(chemin, cles):
            f = Path(d) / chemin
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text("[Desktop Entry]\nType=Application\nName=X\n" + ("" if "Exec=" in cles else "Exec=true %U\n") + cles + "\n[Desktop Action a]\nExec=non\nNoDisplay=true\n")

        web = "MimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;application/pdf;"
        appli("systeme/applications/renard.desktop", web)
        appli("systeme/applications/chrome.desktop", web)
        appli("systeme/applications/cachee.desktop", web + "\nNoDisplay=true")
        appli("systeme/applications/retiree.desktop", web)
        appli("perso/applications/retiree.desktop", "Hidden=true")
        appli("systeme/applications/kde/images.desktop", "MimeType=image/jpeg;image/png;video/mp4;")
        term = "Categories=System;TerminalEmulator;\nExec="
        appli("systeme/applications/a.desktop", term + "/absent/ptyxis --new-window %U")
        appli("systeme/applications/b.desktop", term + "kitty-absent\nX-TerminalArgExec=")
        appli("systeme/applications/c.desktop", term + "alacritty-absent")
        appli("systeme/applications/d.desktop", term + "'abime")

        r = lister()
        assert r["applis"]["web"] == ["chrome", "renard"], r
        assert r["applis"]["photos"] == ["kde-images"] and r["applis"]["agenda"] == [] and r["actuels"]["agenda"] == "", r
        assert [t["commande"] for t in r["terminaux"]] == [["/absent/ptyxis", "--new-window", "--"], ["kitty-absent"], ["alacritty-absent", "-e"]], r
        for choix in ("renard", "chrome"):
            choisir("web", choix)
            assert lister()["actuels"]["web"] == actuel("text/html") == actuel("x-scheme-handler/https") == choix
        choisir("pdf", "renard")
        assert actuel("application/pdf") == "renard" and actuel("text/html") == "chrome"
        appli("systeme/applications/com.chrome.desktop", web + "\nNoDisplay=true\nExec=true --chrome")
        appli("systeme/applications/chrome.desktop", web + "\nExec=true --chrome")
        choisir("pdf", "com.chrome")
        assert actuel("application/pdf") == "com.chrome" and lister()["actuels"]["pdf"] == "chrome"
        config = Path(d) / "config/shell-fedora-hyprland/config.json"
        config.parent.mkdir()
        assert a_lancer("pdf") == ["true", "--chrome"] and a_lancer("agenda") == []
        appli("systeme/applications/e.desktop", term + "sh")
        for contenu, attendu in (('{"terminal": ["env", "--"]}', ["env"]), ('{"terminal": ["env"]}', ["env"]), ('{"terminal": ["absent-xyz", "-e"]}', ["sh"]), ("abime", ["sh"])):
            config.write_text(contenu)
            assert a_lancer("terminal") == attendu, contenu
        choisir("photos", "kde-images")
        fichier = (Path(d) / "config/mimeapps.list").read_text()
        assert "image/png=kde-images.desktop" in fichier and "video/mp4" not in fichier, fichier
    print("ok")


if __name__ == "__main__":
    if sys.argv[1:] == ["--test"]:
        test()
    elif sys.argv[1:] == ["lister"]:
        print(json.dumps(lister(), ensure_ascii=False))
    elif len(sys.argv) == 4 and sys.argv[1] == "choisir" and sys.argv[2] in SORTES:
        choisir(*sys.argv[2:])
    elif len(sys.argv) == 3 and sys.argv[1] == "lancer" and sys.argv[2] in (*SORTES, "terminal"):
        c = a_lancer(sys.argv[2]) or sys.exit("aucune appli par défaut : " + sys.argv[2])
        os.execvp(c[0], c)
    else:
        sys.exit(__doc__)
