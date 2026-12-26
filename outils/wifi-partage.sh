#!/bin/sh
# Mot de passe et QR code d'un réseau Wi-Fi enregistré (modules/dialogues/PartageWifi.qml) : wifi-partage.sh UUID   wifi-partage.sh --test
# Sortie : le mot de passe (ligne vide : aucun, ou pas enregistré), puis le QR code en PNG base64 (rien sans qrencode).
# Le mot de passe ne passe que par des tubes : jamais dans une ligne de commande, visible dans ps.
export LC_ALL=C.UTF-8

# Texte du QR code : NOM MASQUÉ PROTÉGÉ MOT_DE_PASSE. « WPA » vaut aussi pour WPA3, comme le fait nmcli.
texte() {
    echappe() { printf %s "$1" | sed 's/[\\;,:"]/\\&/g'; }
    if [ "$3" = oui ]; then t="T:WPA;S:$(echappe "$1");P:$(echappe "$4")"; else t="T:nopass;S:$(echappe "$1")"; fi
    [ "$2" = yes ] && t="$t;H:true"
    printf 'WIFI:%s;;' "$t"
}

if [ "$1" = --test ]; then
    [ "$(texte 'Ca;fé:"x' no non '')" = 'WIFI:T:nopass;S:Ca\;fé\:\"x;;' ] \
        && [ "$(texte 'Pro\t' yes oui 'a:b,c d')" = 'WIFI:T:WPA;S:Pro\\t;P:a\:b\,c d;H:true;;' ] && echo ok
    exit
fi

s=802-11-wireless
lu=$(nmcli -s -e no -g $s.ssid,$s.hidden,$s-security.key-mgmt,$s-security.psk connection show uuid "$1") || exit
{
    IFS= read -r ssid
    IFS= read -r masque
    IFS= read -r cles
    IFS= read -r psk
} <<FIN
$lu
FIN
printf '%s\n' "$psk"
# Protégé mais sans mot de passe enregistré : un QR code ne servirait à rien
[ -n "$cles" ] && [ -z "$psk" ] && exit
command -v qrencode >/dev/null || exit 0
texte "$ssid" "$masque" "${cles:+oui}" "$psk" | qrencode -t PNG -s 8 -m 4 -o - | base64 -w 0
