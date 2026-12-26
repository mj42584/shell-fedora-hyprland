#!/usr/bin/env python3
"""Couleurs, onglets et invite (starship) de kitty assortis aux panneaux du shell.

Usage : kitty.py "#BB4F4F" "#FFFFFF" "#18232B"   (accent, texte sur l'accent, panneau sombre ; lancé par Theme.qml)
        kitty.py --test

Écrit ~/.config/kitty/shell-fedora-niri.conf, que kitty.conf doit inclure en dernier (install.sh ajoute la ligne),
et ~/.config/kitty/starship.toml (lu si STARSHIP_CONFIG le désigne : export dans ~/.bashrc.d/starship.sh),
puis fait relire leur config aux kitty ouverts. Ne fait rien sans dossier ~/.config/kitty.
"""
import os
import subprocess
import sys

TEXTE = "#ECEEEF"
# Les 16 couleurs du terminal, adoucies ; toutes lisibles (4,5:1) sur un panneau sombre, sauf le noir (0)
ANSI = ["#3A474F", "#E58383", "#9CC79A", "#E3C07C", "#86B6DE", "#CBA0D8", "#82C8C4", "#C8CED2",
        "#8494A0", "#F09A9A", "#B2D9B0", "#F0D196", "#A2CAEB", "#DAB6E5", "#9DDAD6", "#FFFFFF"]


def rgb(hexa):
    h = hexa.lstrip("#")[-6:]  # accepte aussi #AARRGGBB
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def melange(dessus, dessous, part):
    return "#" + "".join(f"{round(a * part + b * (1 - part)):02X}" for a, b in zip(rgb(dessus), rgb(dessous)))


def contraste(a, b):
    def lum(c):
        v = [x / 255 / 12.92 if x <= 10 else ((x / 255 + 0.055) / 1.055) ** 2.4 for x in rgb(c)]
        return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]
    haut, bas = sorted((lum(a), lum(b)), reverse=True)
    return (haut + 0.05) / (bas + 0.05)


def lisible(couleur, fond):
    """L'accent, éclairci juste ce qu'il faut pour se voir sur le fond (curseur, liens)."""
    essais = (melange("#FFFFFF", couleur, i / 20) for i in range(21))
    return next((c for c in essais if contraste(c, fond) >= 4.5), "#FFFFFF")


def pilule(fond, texte, barre, gras):
    """Un onglet en pilule : deux demi-ronds de la couleur du fond autour du titre."""
    f, t, b = (c.lstrip("#") for c in (fond, texte, barre))
    return (f"{{fmt.bg._{b}}}{{fmt.fg._{f}}}\ue0b6{{fmt.bg._{f}}}{{fmt.fg._{t}}}{gras}"
            f"{{bell_symbol}}{{activity_symbol}}{{title if len(title) < 25 else title[:23] + '…'}}"
            f"{{fmt.nobold}}{{fmt.bg._{b}}}{{fmt.fg._{f}}}\ue0b4")


def config(accent, sur_accent, panneau):
    accent, sur_accent, panneau = (melange(c, c, 1) for c in (accent, sur_accent, panneau))  # en #RRGGBB
    vif = lisible(accent, panneau)
    inactif = melange("#FFFFFF", panneau, 0.08)
    discret = melange("#FFFFFF", panneau, 0.72)
    lignes = [
        "# Généré par le shell (outils/kitty.py) : ne pas modifier, il est réécrit à chaque changement de couleur.",
        f"background {panneau}",
        f"foreground {TEXTE}",
        f"selection_background {melange(accent, panneau, 0.4)}",
        f"selection_foreground {TEXTE}",
        f"cursor {vif}",
        f"cursor_text_color {panneau}",
        f"url_color {vif}",
        f"active_border_color {accent}",
        f"inactive_border_color {inactif}",
        f"bell_border_color {vif}",
        f"tab_bar_background {panneau}",
        # Le fond de l'onglet est celui de la barre : c'est le titre qui dessine la pilule
        f"active_tab_background {panneau}",
        f"active_tab_foreground {sur_accent}",
        "active_tab_font_style bold",
        f"inactive_tab_background {panneau}",
        f"inactive_tab_foreground {discret}",
        "tab_bar_style separator",
        'tab_separator " "',
        f'active_tab_title_template "{pilule(accent, sur_accent, panneau, "{fmt.bold}")}"',
        f'tab_title_template "{pilule(inactif, discret, panneau, "")}"',
    ]
    return "\n".join(lignes + [f"color{i} {c}" for i, c in enumerate(ANSI)]) + "\n"


def invite(accent, panneau):
    """Dossier en pilule comme les onglets, branche et état de git, durée au-delà de 2 s ; ❯ dessous, rouge après une erreur.
    Une partie vide ne laisse rien à l'écran."""
    vif = lisible(melange(accent, accent, 1), panneau)
    fond, discret = melange("#FFFFFF", panneau, 0.08), melange("#FFFFFF", panneau, 0.72)
    return f"""# Généré par le shell (outils/kitty.py) : ne pas modifier, il est réécrit à chaque changement de couleur.
format = "($username$hostname )$directory$git_branch$git_state$git_status$python$cmd_duration$line_break$character"

[username]
format = "[$user]({discret})"

[hostname]
format = "[@$hostname]({discret})"

[directory]
format = "[](fg:{fond})[$path( $read_only)](bold fg:{TEXTE} bg:{fond})[](fg:{fond}) "
read_only = ""
truncation_symbol = "…/"

[git_branch]
format = "[$branch]({vif}) "

[git_status]
format = "([$all_status$ahead_behind]({ANSI[3]}) )"

[python]
format = "([$virtualenv]({discret}) )"

[cmd_duration]
format = "[$duration]({discret})"

[character]
success_symbol = "[❯](bold {vif})"
error_symbol = "[❯](bold {ANSI[1]})"
"""


def ecrire(fichier, neuf):
    """Vrai si le contenu a changé."""
    try:
        with open(fichier, encoding="utf-8") as f:
            if f.read() == neuf:
                return False
    except OSError:
        pass
    with open(fichier + ".tmp", "w", encoding="utf-8") as f:
        f.write(neuf)
    os.replace(fichier + ".tmp", fichier)
    return True


def main():
    if sys.argv[1:] == ["--test"]:
        # Les palettes prêtes de Theme.qml : curseur visible, couleurs du terminal lisibles
        for accent, panneau in (("#BB4F4F", "#18232B"), ("#3F6C7F", "#16242B"), ("#2B6FC7", "#171F2E"), ("#94652A", "#28211A"),
                                ("#3E7A52", "#18251D"), ("#8A4F8F", "#261B29"), ("#B84A78", "#2A1A22"), ("#5B6472", "#1E2126")):
            assert contraste(lisible(accent, panneau), panneau) >= 4.5, accent
            assert all(contraste(c, panneau) >= 4.5 for c in ANSI[1:]), panneau
        assert lisible("#FFFFFF", "#18232B") == "#FFFFFF"
        assert "\nbackground #18232B\n" in config("#ffbb4f4f", "#ffffff", "#ff18232b")
        import tomllib
        assert tomllib.loads(invite("#ffbb4f4f", "#18232B"))["character"]
        print("ok")
        return
    if len(sys.argv) != 4:
        sys.exit(__doc__)

    dossier = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "kitty")
    if not os.path.isdir(dossier):
        return
    accent, _, panneau = sys.argv[1:]
    ecrire(os.path.join(dossier, "starship.toml"), invite(accent, panneau))
    if ecrire(os.path.join(dossier, "shell-fedora-niri.conf"), config(*sys.argv[1:])):
        subprocess.run(["pkill", "-USR1", "-u", str(os.getuid()), "-x", "kitty"])


if __name__ == "__main__":
    main()
