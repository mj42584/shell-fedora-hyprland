#!/usr/bin/env python3
"""Dossiers de Papirus à la couleur d'accent du shell.

Usage : dossiers-accent.py "#BB4F4F"   (lancé par Theme.qml à chaque changement d'accent)
        dossiers-accent.py --test

papirus-folders n'offre qu'une palette fixe : on prend la teinte la plus proche de l'accent.
Ne fait rien sans copie perso de Papirus (~/.local/share/icons/Papirus) : sinon papirus-folders
demanderait sudo, et le shell n'a pas de terminal pour le mot de passe.
"""
import colorsys
import os
import shutil
import subprocess
import sys

# Couleur du corps du dossier dans Papirus (64x64/places/folder-<couleur>.svg)
PALETTE = {
    "adwaita": "#93c0ea", "black": "#4f4f4f", "blue": "#5294e2", "bluegrey": "#607d8b",
    "breeze": "#57b8ec", "brown": "#ae8e6c", "carmine": "#a30002", "cyan": "#00bcd4",
    "darkcyan": "#45abb7", "deeporange": "#eb6637", "green": "#87b158", "grey": "#8e8e8e",
    "indigo": "#5c6bc0", "magenta": "#ca71df", "nordic": "#81a1c1", "orange": "#ee923a",
    "palebrown": "#d1bfae", "paleorange": "#eeca8f", "pink": "#f06292", "red": "#e25252",
    "teal": "#16a085", "violet": "#7e57c2", "white": "#e4e4e4", "yellow": "#f9bd30",
}


def rgb(hexa):
    h = hexa.lstrip("#")[-6:]  # accepte aussi #AARRGGBB
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


NEUTRES = {"black", "grey", "white"}


def tsl(hexa):
    r, g, b = (c / 255 for c in rgb(hexa))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    return h, s, l


def plus_proche(accent):
    """Teinte d'abord : un accent sombre ou terne garde sa couleur (le brun reste brun, pas noir)."""
    h, s, l = tsl(accent)
    if s < 0.12:
        return min(NEUTRES, key=lambda n: abs(tsl(PALETTE[n])[2] - l))

    def ecart(nom):
        h2, s2, l2 = tsl(PALETTE[nom])
        dh = min(abs(h - h2), 1 - abs(h - h2))
        return 4 * dh + 0.5 * abs(s - s2) + 0.5 * abs(l - l2)

    return min((n for n in PALETTE if n not in NEUTRES), key=ecart)


def main():
    if sys.argv[1:] == ["--test"]:
        # l'accent par défaut et ses options (CLAUDE.md)
        assert plus_proche("#BB4F4F") == "red"
        assert plus_proche("#3584E4") == "blue"
        assert plus_proche("#94652A") == "brown"
        assert plus_proche("#ff3F6C7F") in ("bluegrey", "darkcyan")
        assert plus_proche("#777777") == "grey"
        print("ok")
        return
    if len(sys.argv) != 2:
        sys.exit(__doc__)

    donnees = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    if not os.path.isfile(os.path.join(donnees, "icons/Papirus/index.theme")):
        return
    outil = shutil.which("papirus-folders") or os.path.expanduser("~/.local/bin/papirus-folders")
    if not os.access(outil, os.X_OK):
        return

    couleur = plus_proche(sys.argv[1])
    # Déjà appliquée : rien à faire (évite de reconstruire le cache d'icônes à chaque démarrage)
    etat = os.path.expanduser("~/.cache/shell-fedora-hyprland/dossiers")
    try:
        with open(etat) as f:
            if f.read().strip() == couleur:
                return
    except OSError:
        pass
    # Papirus (thème clair) et Papirus-Dark (sombre et mixte) ont chacun leurs liens de dossiers
    themes = [t for t in ("Papirus", "Papirus-Dark") if os.path.isfile(os.path.join(donnees, "icons", t, "index.theme"))]
    if all(subprocess.run([outil, "-C", couleur, "--theme", t]).returncode == 0 for t in themes):
        os.makedirs(os.path.dirname(etat), exist_ok=True)
        with open(etat, "w") as f:
            f.write(couleur)


if __name__ == "__main__":
    main()
