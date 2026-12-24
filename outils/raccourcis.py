#!/usr/bin/env python3
"""Touches du shell d'après hyprland.lua et les fichiers qu'il charge, en JSON : {"lanceur": [["Super", "D"]], …}.
hyprctl binds ne dit pas ce que lance un raccourci écrit en Lua : on lit donc le fichier.
shortcut: seulement hl.bind / hl.unbind / raccourci / selecteur avec des touches écrites en clair, par variable ou par une fonction d'une ligne (key("D")) ; une boucle for n'est pas suivie."""
import json
import os
import re
import sys
from pathlib import Path

ACTIONS = {
    "lanceur": r"lanceur (basculer|ouvrir)",
    "glyphes": r"glyphes (basculer|ouvrir)",
    "pleinecran": r"pleinecran basculer",
    "verrou": r"verrou (animer|verrouiller)",
    "vue": r"scrolloverview\.overview",
    "capture": r"capture ouvrir",
    "applis": r"appli-suivante",
    "fenetres": r"fenetre-suivante",
}
NOMS = {"SUPER": "Super", "SHIFT": "Maj", "CTRL": "Ctrl", "CONTROL": "Ctrl", "ALT": "Alt",
        "PRINT": "Impr. écran", "RETURN": "Entrée", "SPACE": "Espace", "TAB": "Tab", "ESCAPE": "Échap", "CODE:49": "²"}
CHAINE = r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
MOT = rf"(?:{CHAINE}|\w+)"
EXPRESSION = rf"{MOT}(?:\s*\.\.\s*{MOT})*"
# local function key(k) return mod .. " + " .. k end
FONCTION = re.compile(rf"(?:\bfunction\s+(\w+)|\b(\w+)\s*=\s*function)\s*\(\s*(\w+)\s*\)\s*return\s+({EXPRESSION})\s*;?\s*end\b")
INSTRUCTION = re.compile(
    rf"(?P<var>\b\w+)\s*=\s*(?P<valeur>{CHAINE})"
    rf"|(?P<appel>\bhl\.bind|\bhl\.unbind|\braccourci|\bselecteur)\s*\(\s*(?P<touches>{EXPRESSION})\s*(?=[,)])"
    rf"|\brequire\s*\(?\s*(?P<module>{CHAINE})")


def sans_commentaires(texte):
    return re.sub(rf"({CHAINE})|--\[\[.*?\]\]|--[^\n]*", lambda m: m[1] or "", texte, flags=re.S)


def deplier(texte):
    """key("O") devient mod .. " + " .. "O", d'après la définition de key."""
    for f in FONCTION.finditer(texte):
        nom, parametre, corps = f[1] or f[2], f[3], f[4]
        texte = re.sub(rf"\b{nom}\s*\(\s*({EXPRESSION})\s*\)(?!\s*return\b)",
                       lambda m: re.sub(MOT, lambda x: m[1] if x[0] == parametre else x[0], corps), texte)
    return texte


def suite(texte, debut):
    """La fin de l'appel, jusqu'à sa parenthèse fermante."""
    niveau = 1
    for m in re.finditer(rf"{CHAINE}|[()]", texte[debut:]):
        niveau += {"(": 1, ")": -1}.get(m[0], 0)
        if niveau == 0:
            return texte[debut:debut + m.start()]
    return texte[debut:]


def lire(dossier, nom, variables, poses, vus):
    fichier = dossier / (nom.replace(".", "/") + ".lua")
    if fichier in vus or not fichier.is_file():
        return
    vus.add(fichier)
    texte = deplier(sans_commentaires(fichier.read_text(errors="replace")))
    for m in INSTRUCTION.finditer(texte):
        if m["var"]:
            variables[m["var"]] = m["valeur"][1:-1]
        elif m["module"]:
            lire(dossier, m["module"][1:-1], variables, poses, vus)
        else:
            mots = [x[1:-1] if x[0] in "\"'" else variables.get(x) for x in re.findall(MOT, m["touches"])]
            if None in mots:
                continue   # touches inconnues : le paramètre d'une fonction, par exemple
            touches = tuple(t.strip().upper() for t in "".join(mots).split("+"))
            if m["appel"] != "hl.bind":
                poses.pop(touches, None)
            if m["appel"] != "hl.unbind":
                poses.setdefault(touches, []).append(suite(texte, m.end()))


def raccourcis(dossier):
    poses = {}
    lire(dossier, "hyprland", {}, poses, set())
    return {nom: [[NOMS.get(t, t.capitalize()) for t in touches]
                  for touches, appels in poses.items() if any(re.search(motif, a) for a in appels)]
            for nom, motif in ACTIONS.items()}


def test():
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        (d / "touches.lua").write_text('hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("qs -c x ipc call capture ouvrir"))')
        (d / "hyprland.lua").write_text('''
local mod = "SUPER"
require("touches")
--[[ hl.bind("SUPER + A", hl.dsp.exec_cmd("lanceur basculer")) ]]
-- raccourci("SUPER + B", "lanceur basculer")
hl.bind(mod .. " + O", function() hl.plugin.scrolloverview.overview("toggle all") end)
hl.bind(mod .. " + Q", hl.dsp.exec_cmd("kitty --title (a"))
hl.bind(mod .. " + V", hl.dsp.exec_cmd("autre"))
local function raccourci(touches, appel) hl.unbind(touches) hl.bind(touches, hl.dsp.exec_cmd(shell .. appel)) end
raccourci("SUPER + Space", "lanceur basculer")
raccourci("Print", "capture ouvrir")
raccourci("SUPER + V", "glyphes basculer presse")
raccourci("SUPER + Z", "pleinecran basculer")
selecteur("ALT + Tab", "appli-suivante", { repeating = true })
selecteur("ALT + code:49", "fenetre-suivante")
hl.unbind("SUPER + Z")
local function key(k) return mod .. " + " .. k end
hl.bind(key("L"), hl.dsp.exec_cmd("verrou animer"))
local maj = function(k)
    return mod .. " + SHIFT + " .. k
end
hl.bind(maj("L"), hl.dsp.exec_cmd("verrou verrouiller"))
''')
        r = raccourcis(d)
    assert r == {"lanceur": [["Super", "Espace"]], "glyphes": [["Super", "V"]], "pleinecran": [], "verrou": [["Super", "L"], ["Super", "Maj", "L"]],
                 "vue": [["Super", "O"]], "capture": [["Super", "Maj", "S"], ["Impr. écran"]],
                 "applis": [["Alt", "Tab"]], "fenetres": [["Alt", "²"]]}, r
    print("ok")


if __name__ == "__main__":
    if "--test" in sys.argv:
        test()
    else:
        config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "hypr"
        if not (config / "hyprland.lua").is_file():
            sys.exit(f"{config}/hyprland.lua introuvable")
        print(json.dumps(raccourcis(config), ensure_ascii=False))
