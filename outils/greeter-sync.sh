#!/bin/sh
# Recopie l'apparence du shell pour le greeter : accent, fond des panneaux, fond d'écran, photo du compte.
# Appelé par Theme.qml à chaque changement ; ne fait rien tant que le greeter n'est pas installé
# (dossier /etc/greetd/shell-fedora-niri/theme absent ou pas à nous).
#   greeter-sync.sh ACCENT SUR_ACCENT PANNEAU FOND [SESSION]
# Sans argument : valeurs lues dans ~/.config/shell-fedora-niri (installation, essai).
# shortcut: sans argument, une palette prête ou des panneaux personnalisés ne sont pas lus ; le shell les recopie à son démarrage.
set -eu
dossier="${GREETER_THEME:-/etc/greetd/shell-fedora-niri/theme}"
[ -d "$dossier" ] && [ -w "$dossier" ] || exit 0

if [ $# -ge 4 ]; then
    accent="$1"; surAccent="$2"; panneau="$3"; source="$4"; session="${5:-}"
else
    conf="${XDG_CONFIG_HOME:-$HOME/.config}/shell-fedora-niri"
    lire() { python3 -c "import json,sys
try: print(eval(sys.argv[2], {'c': json.load(open(sys.argv[1]))}) or '')
except Exception: print('')" "$1" "$2"; }
    session="$(lire "$conf/config.json" "c['connexionSession']")"
    couleurs="$conf/couleurs.json"
    [ "$(lire "$conf/config.json" "not c.get('couleursAuto', True)")" != True ] || couleurs=""
    [ "$(lire "$conf/config.json" "not c.get('connexionSuit', True)")" != True ] || { conf=""; couleurs=""; }
    accent="$(lire "$couleurs" "c['accent']")"
    [ -n "$accent" ] || accent="$(lire "$conf/config.json" "c['accent']")"
    [ -n "$accent" ] || accent="#BB4F4F"
    surAccent="$(lire "$couleurs" "c['surAccent']")"; [ -n "$surAccent" ] || surAccent="#FFFFFF"
    panneau="$(lire "$couleurs" "c['sombre']['panneau']")"; [ -n "$panneau" ] || panneau="#18232B"
    source="$(lire "$conf/config.json" "c['fondEcran']")"
    [ -n "$source" ] || source="$(cd "$(dirname "$0")/.." && pwd)/design/fond-lune.jpg"
fi

# Fond : copié seulement s'il a changé (fichier neuf = contexte SELinux du dossier, lisible par greetd)
fond=""
if [ -f "$source" ]; then
    ext="${source##*.}"
    fond="fond.$ext"
    if ! cmp -s "$source" "$dossier/$fond"; then
        cp -f "$source" "$dossier/$fond.tmp" && chmod 644 "$dossier/$fond.tmp" && mv -f "$dossier/$fond.tmp" "$dossier/$fond"
    fi
    for f in "$dossier"/fond.*; do [ "$f" = "$dossier/$fond" ] || rm -f "$f"; done
fi

avatar=""
if [ -f "$HOME/.face" ]; then
    avatar="avatar"
    cmp -s "$HOME/.face" "$dossier/avatar" || { cp -f "$HOME/.face" "$dossier/avatar" && chmod 644 "$dossier/avatar"; }
else
    rm -f "$dossier/avatar"
fi

nom="$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1)"
[ -n "$nom" ] || nom="$USER"
nom="$(printf %s "$nom" | sed 's/[\\"]/\\&/g')"

cat > "$dossier/profil.json.tmp" <<FIN
{
    "accent": "$accent",
    "surAccent": "$surAccent",
    "panneau": "$panneau",
    "fond": "$fond",
    "avatar": "$avatar",
    "identifiant": "$USER",
    "nom": "$nom",
    "session": "$session"
}
FIN
mv -f "$dossier/profil.json.tmp" "$dossier/profil.json"
