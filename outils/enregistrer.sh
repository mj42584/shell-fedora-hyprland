#!/bin/sh
# Enregistrement d'écran pour l'outil de capture : enregistrer.sh FICHIER SON [options de wf-recorder…]
# SON : aucun | micro | systeme | les-deux. « les-deux » mélange le micro et le son du PC dans une sortie
# virtuelle le temps de l'enregistrement. SIGTERM (bouton Arrêter) termine le fichier proprement.
f=$1
son=$2
shift 2
mkdir -p "${f%/*}" || exit 1

modules=""
nettoyer() {
    for m in $modules; do pactl unload-module "$m"; done
}
trap nettoyer EXIT

case $son in
    micro) set -- "$@" --audio="$(pactl get-default-source)" ;;
    systeme) set -- "$@" --audio="$(pactl get-default-sink).monitor" ;;
    les-deux)
        micro=$(pactl get-default-source)
        sortie=$(pactl get-default-sink).monitor
        modules=$(pactl load-module module-null-sink sink_name=capture-mixage sink_properties=device.description=Capture) || exit 1
        modules="$(pactl load-module module-loopback source="$micro" sink=capture-mixage latency_msec=20) $modules"
        modules="$(pactl load-module module-loopback source="$sortie" sink=capture-mixage latency_msec=20) $modules"
        set -- "$@" --audio=capture-mixage.monitor
        ;;
esac

wf-recorder -f "$f" "$@" &
pid=$!
trap 'kill -INT "$pid"' TERM INT
wait "$pid"
# wait rend la main dès le signal : attendre que wf-recorder ait fini d'écrire
wait "$pid"
