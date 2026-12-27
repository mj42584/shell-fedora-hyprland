#!/bin/sh
# Lance le shell et le relance s'il s'arrête sans qu'on l'ait demandé : gardien.sh [-c NOM | -p DOSSIER]
# Trois arrêts en moins d'une minute chacun : il abandonne, et verrouille l'écran avec swaylock à la place du shell (secours).
# Pas un service systemd : les applis ouvertes par le shell perdraient les variables de hyprland.lua et seraient tuées avec lui.
# Quickshell se relance déjà seul après un plantage (même PID), sauf dans ses 10 premières secondes ou s'il est tué.
# Voulus, donc respectés : sortie normale (0), Ctrl+C (130), SIGTERM (143, outils/maj.py).
soi=$(cd "$(dirname "$0")" && pwd)/${0##*/}

verrouiller() {
    # Le shell est revenu entre-temps : il verrouille lui-même
    timeout 5 qs "$GARDIEN_OPTION" "$GARDIEN_CONFIG" ipc call verrou etat >/dev/null 2>&1 && return
    # L’anneau toujours affiché : sans lui, rien ne dit qu’on attend un mot de passe
    swaylock -f -c 18232B --indicator-idle-visible
}

if [ "$1" = --verrouiller ]; then
    verrouiller
    exit
fi

if [ "$1" = --test ]; then
    # Faux programmes : qs rend les codes de « codes », un par lancement ; les autres notent leur appel
    t=$(mktemp -d) && mkdir "$t/bin" "$t/shell-fedora-hyprland"
    cat > "$t/bin/qs" <<'FIN'
#!/bin/sh
case "$*" in *"ipc call"*) exit 255 ;; esac
echo "qs $*" >> "$T/appels"
code=$(head -n 1 "$T/codes") && sed -i 1d "$T/codes"
exit "${code:-0}"
FIN
    cat > "$t/bin/hyprctl" <<'FIN'
#!/bin/sh
[ "$1" = locked ] && echo "$VERROU"
[ "$VERROU" != fini ]
FIN
    printf '#!/bin/sh\nexit 0\n' > "$t/bin/sleep"
    for p in swaylock swayidle; do printf '#!/bin/sh\necho "%s $*" >> "$T/appels"\n' $p > "$t/bin/$p"; done
    chmod +x "$t/bin/"*
    echo '{"verrouMinutes": 7, "verrouAvantVeille": false}' > "$t/shell-fedora-hyprland/config.json"
    attendre() { # verrou, codes de qs, appels attendus
        rm -f "$t/appels"
        printf '%s\n' $2 > "$t/codes"
        T=$t VERROU=$1 PATH=$t/bin:$PATH XDG_RUNTIME_DIR=$t XDG_CONFIG_HOME=$t sh "$soi" -c x >/dev/null 2>&1
        recu=$(sed "s#'[^']*/#'#" "$t/appels" | tr '\n' ';')
        [ "$recu" = "$3" ] || { echo "échec ($1, $2) : $recu"; exit 1; }
    }
    attendre false "0" "qs -c x;"                          # arrêt voulu
    attendre false "143" "qs -c x;"                        # SIGTERM
    attendre false "255 0" "qs -c x;qs -c x;"              # planté une fois : relancé
    attendre fini "1 0" "qs -c x;"                         # déconnexion
    idle="swayidle -w lock 'gardien.sh' --verrouiller timeout 420 '$soi' --verrouiller;"
    attendre false "1 137 255" "qs -c x;qs -c x;qs -c x;$idle"
    attendre true "1 1 1" "qs -c x;qs -c x;qs -c x;swaylock -f -c 18232B --indicator-idle-visible;$idle"   # planté écran verrouillé
    rm -r "$t"
    echo ok
    exit
fi

# Le dossier du shell peut porter un autre nom : celui par lequel on a été appelé
GARDIEN_OPTION=${1:--c}
GARDIEN_CONFIG=${2:-$(basename "$(dirname "$(dirname "$soi")")")}
export GARDIEN_OPTION GARDIEN_CONFIG

# Un seul gardien : le précédent (peut-être en secours) laisse la place
pid=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/shell-fedora-hyprland-gardien.pid
ancien=$(cat "$pid" 2>/dev/null)
[ -n "$ancien" ] && grep -qs gardien.sh "/proc/$ancien/cmdline" && kill "$ancien"
echo $$ > "$pid"

arrets=0
while [ "$arrets" -lt 3 ]; do
    debut=$(date +%s)
    qs "$GARDIEN_OPTION" "$GARDIEN_CONFIG"
    code=$?
    case $code in 0 | 130 | 143) exit ;; esac
    sleep 1
    hyprctl locked >/dev/null 2>&1 || exit   # session finie : Hyprland n'est plus là
    [ $(($(date +%s) - debut)) -lt 60 ] || arrets=0
    arrets=$((arrets + 1))
    echo "gardien : le shell s'est arrêté (code $code), arrêt court n° $arrets" >&2
done

# ---- Secours ----
case $LANG in
    fr*) texte="Le shell ne démarre plus. Verrouillage de secours actif. Pour réparer : shell-maj retour" ;;
    *) texte="The shell no longer starts. Fallback screen lock is on. To repair it: shell-maj retour" ;;
esac
hyprctl notify 3 20000 0 "$texte" >/dev/null
hyprctl locked | grep -q true && verrouiller
# Les réglages du shell : minutes avant le verrouillage (0 = jamais), verrouiller avant la veille
# shellcheck disable=SC2046  # deux nombres, à séparer
set -- $(python3 -c '
import json, sys
try:
    c = json.load(open(sys.argv[1]))
except (OSError, ValueError):
    c = {}
print(int(c.get("verrouMinutes", 5) * 60), int(c.get("verrouAvantVeille", True)))' "${XDG_CONFIG_HOME:-$HOME/.config}/shell-fedora-hyprland/config.json")
secondes=${1:-300} veille=${2:-1}
commande="'$soi' --verrouiller"
set -- lock "$commande"
[ "$secondes" -gt 0 ] && set -- "$@" timeout "$secondes" "$commande"
[ "$veille" = 1 ] && set -- "$@" before-sleep "$commande"
# setpriv : il s'arrête avec le gardien
setpriv --pdeathsig TERM swayidle -w "$@"
