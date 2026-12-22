#!/bin/sh
# Essai du greeter dans une fenêtre, avec un faux greetd (mot de passe : test) et le thème recopié
# dans un dossier temporaire. Rien n'est installé, aucune session n'est lancée.
set -eu
depot="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
pid=""
trap 'kill $pid 2>/dev/null; rm -rf "$tmp"' EXIT INT TERM
mkdir "$tmp/theme"
# Copie sans liens : Quickshell refuse un module hors du dossier de la config
cp -rL "$depot/greeter" "$tmp/greeter"
GREETER_THEME="$tmp/theme" "$depot/outils/greeter-sync.sh"
python3 "$depot/outils/faux-greetd.py" "$tmp/greetd.sock" &
pid=$!
sleep 0.5
GREETD_SOCK="$tmp/greetd.sock" GREETER_ESSAI=1 GREETER_THEME="$tmp/theme" GREETER_ETAT="$tmp/etat.json" \
    QS_ICON_THEME=Papirus-Dark qs -p "$tmp/greeter"
echo "--- état enregistré :"; cat "$tmp/etat.json" 2>/dev/null || echo "(aucun)"
