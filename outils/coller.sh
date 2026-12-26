#!/bin/sh
# Colle le presse-papiers dans la fenêtre active, une fois le focus rendu par le panneau de Super+V : coller.sh [image]   coller.sh --test
# Ctrl+V, et Ctrl+Maj+V dans un terminal. Maj+Inser ne va pas : Firefox et kitty y collent la sélection primaire.

# Un terminal se reconnaît à la catégorie de son .desktop, qui porte le nom de la classe de sa fenêtre
terminal() {
    [ -n "$1" ] || return 1
    dossiers=${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
    ancien=$IFS
    IFS=:
    for d in $dossiers; do
        if [ -f "$d/applications/$1.desktop" ]; then
            IFS=$ancien
            grep -q '^Categories=.*TerminalEmulator' "$d/applications/$1.desktop"
            return
        fi
    done
    IFS=$ancien
    return 1
}

if [ "$1" = --test ]; then
    d=$(mktemp -d) && mkdir "$d/applications" || exit 1
    echo 'Categories=System;TerminalEmulator;' > "$d/applications/kitty.desktop"
    echo 'Categories=Network;WebBrowser;' > "$d/applications/firefox.desktop"
    XDG_DATA_HOME=$d/vide XDG_DATA_DIRS=/rien:$d
    terminal kitty && ! terminal firefox && ! terminal inconnue && ! terminal "" && echo ok
    code=$?
    rm -r "$d"
    exit $code
fi

sleep 0.25
if [ "$1" != image ] && terminal "$(hyprctl activewindow | sed -n 's/^[[:space:]]*class: //p')"; then
    wtype -M ctrl -M shift v -m shift -m ctrl
else
    wtype -M ctrl v -m ctrl
fi
