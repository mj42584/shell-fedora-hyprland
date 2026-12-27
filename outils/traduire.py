#!/usr/bin/env python3
"""Traductions du shell (traductions/LISEZMOI.md).

  traduire.py de       crée traductions/de.json, ou y ajoute les nouveaux textes ; ce qui est traduit est gardé
  traduire.py --test   vérifie tous les fichiers ; l'anglais doit être complet, il remplace ce qui manque aux autres
"""
import json
import re
import sys
from pathlib import Path

DEPOT = Path(__file__).resolve().parent.parent
DOSSIER = DEPOT / "traductions"
# Langue.tr("…") en QML, tr("…") en Python ; les guillemets et \n s'écrivent pareil en JSON
APPEL = re.compile(r'\btr\(\s*("(?:[^"\\]|\\.)*")')


def textes():
    """Les textes français du code, dans l'ordre des fichiers."""
    tout = {}
    for f in sorted(DEPOT.rglob("*.qml")) + [DEPOT / "outils/maj.py"]:
        for t in APPEL.findall(f.read_text(encoding="utf-8")):
            tout[json.loads(t)] = ""
    for nom, b in json.loads((DEPOT / "outils/briques.json").read_text(encoding="utf-8")).items():
        if nom != "_":
            tout[b["dit"]] = ""
            if " " in b["nom"]:  # « Icônes Papirus » ; les autres sont des noms propres
                tout[b["nom"]] = ""
    return tout


def valeurs(texte):
    return sorted(set(re.findall(r"%\d", texte)))


def completer(code):
    if not re.fullmatch(r"[a-z]{2,3}(_[A-Za-z]+)*", code) or code.split("_")[0] == "fr":
        sys.exit("Code de langue attendu : de, es, pt_BR… (le français est dans le code)")
    fichier = DOSSIER / (code + ".json")
    avant = json.loads(fichier.read_text(encoding="utf-8")) if fichier.exists() else {}
    apres = {t: avant.pop(t, "") for t in textes()}
    fichier.write_text(json.dumps(apres, ensure_ascii=False, indent=4) + "\n", encoding="utf-8")
    for t, traduit in avant.items():
        print(f"retiré, plus dans le shell : {t!r} → {traduit!r}")
    print(f"{fichier.relative_to(DEPOT)} : {sum(map(bool, apres.values()))} textes traduits sur {len(apres)}")


def tester():
    voulus, erreurs = textes(), []
    for fichier in sorted(DOSSIER.glob("*.json")):
        traduits = json.loads(fichier.read_text(encoding="utf-8"))
        for t, traduit in traduits.items():
            if t not in voulus:
                erreurs.append(f"{fichier.name} : texte absent du shell : {t!r}")
            elif traduit and valeurs(t) != valeurs(traduit):
                erreurs.append(f"{fichier.name} : %1, %2… différents : {t!r} → {traduit!r}")
        manque = [t for t in voulus if not traduits.get(t)]
        if fichier.stem == "en":
            erreurs += [f"en.json : à traduire : {t!r}" for t in manque]
        elif manque:
            print(f"{fichier.name} : {len(manque)} textes pas encore traduits")
    if erreurs:
        sys.exit("\n".join(erreurs))
    print("ok")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    tester() if sys.argv[1] == "--test" else completer(sys.argv[1])
