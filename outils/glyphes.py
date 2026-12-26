#!/usr/bin/env python3
"""Émojis et caractères pour le panneau Presse-papiers / Émojis / Caractères du shell.

Écrit sur la sortie standard un JSON lu une fois par services/Glyphes.qml :
  {"emojis": [{"e", "n", "m", "g", "t"?}], "caracteres": [{"c", "n", "m", "g"}], "erreur"?}   (erreur : le fichier introuvable)
e/c : le glyphe ; n : son nom (dans la langue du shell pour les émojis) ; m : texte de recherche (minuscules, sans accents) ;
g : indice de la catégorie (voir Glyphes.qml) ; t : les 5 tons de peau, quand l'émoji en a.

Sources (paquets Fedora) : unicode-emoji (liste et groupes), cldr-emoji-annotation (noms et mots-clés
dans la langue du shell) ; les caractères viennent de la base Unicode de Python (noms en anglais).
Usage : glyphes.py [dossier-unicode] [--langue fr]   (par défaut /usr/share/unicode)
"""
import argparse
import json
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET
from pathlib import Path

options = argparse.ArgumentParser()
options.add_argument("dossier", nargs="?", default="/usr/share/unicode")
options.add_argument("--langue", default="fr")
options = options.parse_args()
BASE = Path(options.dossier)

# Groupes de emoji-test.txt, dans l'ordre des catégories du shell (« Component » est écarté)
GROUPES = ["Smileys & Emotion", "People & Body", "Animals & Nature", "Food & Drink", "Travel & Places",
           "Activities", "Objects", "Symbols", "Flags"]

# Catégories de caractères, dans l'ordre du shell : plages de points de code
CARACTERES = [
    [(0x2010, 0x205E), (0xA1, 0xA1), (0xA7, 0xA7), (0xAB, 0xAB), (0xB6, 0xB7), (0xBB, 0xBB), (0xBF, 0xBF)],  # Ponctuation
    [(0x20A0, 0x20C0), (0x24, 0x24), (0xA2, 0xA5)],                                                        # Devises
    [(0xC0, 0xFF), (0x100, 0x17F), (0x1E9E, 0x1E9E)],                                                     # Latin
    [(0x391, 0x3C9)],                                                                                     # Grec
    [(0x2190, 0x21FF), (0x27F0, 0x27FF), (0x2B00, 0x2B11)],                                               # Flèches
    [(0x2200, 0x22FF), (0xB1, 0xB1), (0xD7, 0xD7), (0xF7, 0xF7), (0xAC, 0xAC)],                           # Maths
    [(0x2070, 0x209C), (0xB2, 0xB3), (0xB9, 0xB9), (0xBC, 0xBE), (0x2150, 0x218B), (0x2460, 0x24FF)],    # Nombres
    [(0x25A0, 0x25FF), (0x2500, 0x257F), (0x2700, 0x27BF)],                                              # Formes
    [(0x2100, 0x214F), (0x2300, 0x23FF), (0xA9, 0xA9), (0xAE, 0xAE), (0xB0, 0xB0)],                      # Technique
]

TONS = range(0x1F3FB, 0x1F400)


def simple(texte):
    """Minuscules, sans accents : la recherche du shell compare sous cette forme."""
    nfd = unicodedata.normalize("NFD", texte.lower().replace("œ", "oe"))
    return "".join(c for c in nfd if not unicodedata.combining(c))


def sans_fe0f(s):
    return s.replace("️", "")


def annotations():
    """{glyphe sans FE0F: (nom, mots-clés)} depuis le CLDR (de base, puis dérivées : tons, drapeaux…)."""
    noms, mots = {}, {}
    for dossier in ("annotations", "annotationsDerived"):
        fichier = BASE / "cldr/common" / dossier / f"{options.langue}.xml"
        if not fichier.exists():
            fichier = fichier.with_name(options.langue.split("_")[0] + ".xml")
        if not fichier.exists():
            continue
        for a in ET.parse(fichier).iter("annotation"):
            cle = sans_fe0f(a.get("cp", ""))
            if a.get("type") == "tts":
                noms[cle] = a.text or ""
            else:
                mots[cle] = (a.text or "").replace(" | ", " ")
    return {k: (noms.get(k, ""), mots.get(k, "")) for k in set(noms) | set(mots)}


def emojis():
    fichier = BASE / "emoji/emoji-test.txt"
    if not fichier.exists():
        return [], str(fichier)
    noms = annotations()
    liste, par_cle, groupe = [], {}, -1
    ligne_re = re.compile(r"^([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E[\d.]+ (.+)$")
    for ligne in fichier.read_text(encoding="utf-8").splitlines():
        if ligne.startswith("# group:"):
            nom = ligne[8:].strip()
            groupe = GROUPES.index(nom) if nom in GROUPES else -1
            continue
        m = ligne_re.match(ligne)
        if not m or groupe < 0:
            continue
        points = [int(x, 16) for x in m.group(1).split()]
        e, anglais = m.group(2), m.group(3)
        tons = {p for p in points if p in TONS}
        if tons:
            # Variante de ton : rangée sous l'émoji de base, si elle n'a qu'un seul ton
            if len(tons) == 1:
                base = par_cle.get(sans_fe0f("".join(chr(p) for p in points if p not in TONS)))
                if base is not None:
                    base.setdefault("t", [None] * 5)[tons.pop() - 0x1F3FB] = e
            continue
        nom, mots = noms.get(sans_fe0f(e), ("", ""))
        entree = {"e": e, "n": nom or anglais, "m": simple(f"{nom} {mots} {anglais}"), "g": groupe}
        liste.append(entree)
        par_cle[sans_fe0f(e)] = entree
    for entree in liste:
        if "t" in entree and None in entree["t"]:
            del entree["t"]  # tons incomplets (couples à deux tons…) : on garde l'émoji de base seulement
    return liste, None


def caracteres():
    liste, vus = [], set()
    for g, plages in enumerate(CARACTERES):
        for debut, fin in plages:
            for p in range(debut, fin + 1):
                c = chr(p)
                nom = unicodedata.name(c, "")
                if not nom or p in vus or unicodedata.category(c) in ("Cn", "Cc", "Cf", "Mn", "Zs"):
                    continue
                vus.add(p)
                code = f"U+{p:04X}"
                liste.append({"c": c, "n": f"{nom.lower()} ({code})", "m": simple(f"{nom} {code} {p:04x}"), "g": g})
    return liste


if __name__ == "__main__":
    e, erreur = emojis()
    sortie = {"emojis": e, "caracteres": caracteres()}
    if erreur:
        sortie["erreur"] = erreur
    json.dump(sortie, sys.stdout, ensure_ascii=False, separators=(",", ":"))
