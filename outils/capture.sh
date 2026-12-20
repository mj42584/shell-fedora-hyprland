#!/bin/sh
# Image de l'outil de capture : capture.sh zone|fenetre [options de grim…]
# Enregistre dans Images › Screenshots (dossier du système), copie dans le presse-papiers, notifie ; un clic sur la notification ouvre l'image.
type=$1
shift
d=$(xdg-user-dir PICTURES 2>/dev/null)
[ -n "$d" ] && [ "$d" != "$HOME" ] || d=$HOME/Pictures
f="$d/Screenshots/Capture d’écran du $(date '+%Y-%m-%d %H-%M-%S').png"
mkdir -p "${f%/*}" || exit 1
case $type in
    # Fenêtre active : position et taille données par Hyprland
    fenetre)
        g=$(hyprctl activewindow -j | python3 -c 'import json, sys; w = json.load(sys.stdin); print("%d,%d %dx%d" % (*w["at"], *w["size"]))') || exit 1
        grim -g "$g" "$f" && wl-copy -t image/png < "$f" || exit 1 ;;
    *) grim "$@" "$f" && wl-copy -t image/png < "$f" || exit 1 ;;
esac
(
    a=$(notify-send -a "Capture d’écran" -i "$f" -A default=Ouvrir "Capture d’écran effectuée" "Copiée dans le presse-papiers et enregistrée dans ${d##*/} › Screenshots")
    [ "$a" = default ] && xdg-open "$f"
) >/dev/null 2>&1 &
