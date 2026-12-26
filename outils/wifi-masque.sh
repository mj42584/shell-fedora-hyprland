#!/bin/sh
# Rejoint un réseau Wi-Fi masqué, ce que Quickshell.Networking ne sait pas faire (services/Reseau.qml).
#   printf '%s\n' "$motdepasse" | wifi-masque.sh NOM      (ligne vide : réseau ouvert)
# Le mot de passe arrive par stdin et part de même vers nmcli : jamais dans une ligne de commande, visible dans ps.
# shortcut: WPA2 et WPA2/WPA3 seulement, et nmcli retire une espace en début de mot de passe ; ajouter le choix de la sécurité si un réseau WPA3 seul se présente.
# Code de sortie : celui de nmcli (4 = refusé, 3 = délai dépassé, 10 = introuvable). Raté, le profil est retiré.
ssid="$1"
IFS= read -r psk
export LC_ALL=C.UTF-8

id="$(cat /proc/sys/kernel/random/uuid)"
set --
[ -z "$psk" ] || set -- wifi-sec.key-mgmt wpa-psk
nmcli connection add type wifi con-name "$ssid" connection.uuid "$id" ssid "$ssid" wifi.hidden yes connection.autoconnect no "$@" >/dev/null || exit
# Aussi quand le shell annule (SIGTERM)
trap 'nmcli connection delete uuid "$id" >/dev/null 2>&1' EXIT
trap 'exit 1' INT TERM
if [ -n "$psk" ]; then
    printf 'set wifi-sec.psk %s\nsave persistent\nquit\n' "$psk" | nmcli connection edit uuid "$id" >/dev/null 2>&1 || exit
fi
nmcli --wait 60 connection up uuid "$id" >/dev/null &
wait $! || exit
trap - EXIT INT TERM
nmcli connection modify uuid "$id" connection.autoconnect yes
