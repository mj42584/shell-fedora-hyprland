#!/bin/sh
# Commande du greeter dans /etc/greetd/config.toml (posée par greeter/installer.sh).
# Démarre le Hyprland du greeter ; s'il échoue, ou si Quickshell a planté, on retombe sur tuigreet.
etat="${HOME:-/var/lib/greetd}"
marque="$etat/.greeter-echec"
rm -f "$marque"
# HYPRLAND_NO_SD_VARS : pas de cibles systemd de session (hyprland-session.target…) pour le compte greetd,
# que SELinux refuse de toute façon (xdm_t) ; l'écran de connexion n'en a pas besoin
HYPRLAND_NO_SD_VARS=1 Hyprland -c /etc/greetd/shell-fedora-hyprland/hyprland.lua >"$etat/greeter.log" 2>&1
code=$?
# Entre le greeter et la session, l'écran repasse un instant sur la console : on l'efface et on cache le curseur,
# pour rester dans le noir du fondu de sortie au lieu de montrer le texte du démarrage
printf '\033[2J\033[H\033[?25l'
if [ "$code" -ne 0 ] || [ -e "$marque" ]; then
    exec tuigreet --time --remember --remember-session --cmd start-hyprland
fi
