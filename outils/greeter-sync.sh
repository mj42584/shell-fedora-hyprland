#!/bin/sh
# Recopie l'apparence du shell pour le greeter : accent, fond des panneaux, fond d'écran, photo du compte, curseur, langue.
# Appelé par Theme.qml à chaque changement ; ne fait rien tant que le greeter n'est pas installé
# (dossier /etc/greetd/shell-fedora-hyprland/theme absent ou pas à nous).
#   greeter-sync.sh ACCENT SUR_ACCENT PANNEAU FOND [SESSION [CURSEUR TAILLE [LANGUE]]]
# Sans argument : valeurs lues dans ~/.config/shell-fedora-hyprland (installation, essai).
# shortcut: sans argument, une palette prête ou des panneaux personnalisés ne sont pas lus ; le shell les recopie à son démarrage.
set -eu
dossier="${GREETER_THEME:-/etc/greetd/shell-fedora-hyprland/theme}"
[ -d "$dossier" ] && [ -w "$dossier" ] || exit 0

if [ $# -ge 4 ]; then
    accent="$1"; surAccent="$2"; panneau="$3"; source="$4"; session="${5:-}"; curseur="${6:-}"; taille="${7:-24}"; langue="${8:-fr}"
else
    conf="${XDG_CONFIG_HOME:-$HOME/.config}/shell-fedora-hyprland"
    lire() { python3 -c "import json,sys
try: print(eval(sys.argv[2], {'c': json.load(open(sys.argv[1]))}) or '')
except Exception: print('')" "$1" "$2"; }
    session="$(lire "$conf/config.json" "c['connexionSession']")"
    langue="$(lire "$conf/config.json" "c['langue']")"
    [ -n "$langue" ] || langue="${LANG%%.*}"
    case $langue in ""|C|POSIX) langue=fr ;; esac
    couleurs="$conf/couleurs.json"
    [ "$(lire "$conf/config.json" "not c.get('couleursAuto', True)")" != True ] || couleurs=""
    [ "$(lire "$conf/config.json" "not c.get('connexionSuit', True)")" != True ] || { conf=""; couleurs=""; }
    curseur="$(lire "$conf/config.json" "c['curseur']")"
    taille="$(lire "$conf/config.json" "c['curseurTaille']")"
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

# Curseur : le thème choisi peut être dans ~, que greetd ne lit pas ; recopié seulement s'il a changé.
# greeter/hyprland.lua le lit au démarrage ; sans lui, Adwaita
origine=""
if [ -n "$curseur" ]; then
    ancien="$IFS"; IFS=:
    for d in "${XDG_DATA_HOME:-$HOME/.local/share}" "$HOME/.icons" ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
        [ "$d" = "$HOME/.icons" ] || d="$d/icons"
        [ ! -d "$d/$curseur/cursors" ] || { origine="$d/$curseur"; break; }
    done
    IFS="$ancien"
fi
copie="$dossier/icons/curseur"
if [ -z "$origine" ]; then
    rm -rf "$dossier/icons"
else
    marque="$origine $(stat -Lc %Y "$origine/cursors")"
    if [ "$(cat "$copie/origine" 2>/dev/null)" != "$marque" ]; then
        rm -rf "$dossier/icons"
        mkdir -p "$copie/cursors"
        # Sans -a : il garderait le contexte SELinux du dossier personnel
        cp -rd "$origine/cursors/." "$copie/cursors/"
        [ ! -f "$origine/index.theme" ] || cp "$origine/index.theme" "$copie/"
        printf '%s\n' "$marque" > "$copie/origine"
    fi
    printf '%s\n' "$taille" > "$copie/taille"
    chmod -R u+w,a+rX "$dossier/icons"
fi

# Textes dans la langue du shell ; en français, il n'y a rien à traduire
traduction="$(cd "$(dirname "$0")/.." && pwd)/traductions"
[ -f "$traduction/$langue.json" ] || langue="${langue%%_*}"
[ "$langue" = fr ] || [ -f "$traduction/$langue.json" ] || langue=en
if [ "$langue" = fr ]; then
    rm -f "$dossier/traduction.json"
else
    cp -f "$traduction/$langue.json" "$dossier/traduction.json.tmp" && chmod 644 "$dossier/traduction.json.tmp" && mv -f "$dossier/traduction.json.tmp" "$dossier/traduction.json"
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
    "session": "$session",
    "langue": "$langue"
}
FIN
mv -f "$dossier/profil.json.tmp" "$dossier/profil.json"
