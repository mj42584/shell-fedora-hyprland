#!/bin/sh
# Lancé par le Hyprland du greeter. Quand Quickshell s'arrête (session lancée, ou plantage), Hyprland s'arrête aussi
# et greetd démarre la session. Un plantage laisse une marque : lancer.sh repasse alors sur tuigreet.
export QS_ICON_THEME=Papirus-Dark
qs -p /etc/greetd/shell-fedora-hyprland || touch "${HOME:-/var/lib/greetd}/.greeter-echec"
exec hyprctl dispatch 'hl.dsp.exit()'
