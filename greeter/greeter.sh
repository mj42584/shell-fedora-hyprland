#!/bin/sh
# Lancé par le Niri du greeter. Quand Quickshell s'arrête (session lancée, ou plantage), Niri s'arrête aussi
# et greetd démarre la session. Un plantage laisse une marque : lancer.sh repasse alors sur tuigreet.
export QS_ICON_THEME=Papirus-Dark
qs -p /etc/greetd/shell-fedora-niri || touch "${HOME:-/var/lib/greetd}/.greeter-echec"
exec niri msg action quit --skip-confirmation
