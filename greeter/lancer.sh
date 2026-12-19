#!/bin/sh
# Commande du greeter dans /etc/greetd/config.toml (posée par greeter/installer.sh).
# Démarre le Niri du greeter ; s'il échoue, ou si Quickshell a planté, on retombe sur tuigreet.
etat="${HOME:-/var/lib/greetd}"
marque="$etat/.greeter-echec"
rm -f "$marque"
niri -c /etc/greetd/shell-fedora-niri/niri.kdl >"$etat/greeter.log" 2>&1
code=$?
if [ "$code" -ne 0 ] || [ -e "$marque" ]; then
    exec tuigreet --time --remember --remember-session --cmd niri-session
fi
