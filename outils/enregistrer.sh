#!/bin/sh
# Enregistrement d'écran pour l'outil de capture : enregistrer.sh SON [options de wf-recorder…]
# Fichier dans Vidéos › Screencasts (dossier du système) ; à la fin, une notification dont le clic ouvre la vidéo.
# SON : aucun | micro | systeme | les-deux. « les-deux » mélange le micro et le son du PC dans une sortie
# virtuelle le temps de l'enregistrement. SIGTERM (bouton Arrêter) termine le fichier proprement.
# Textes : ceux du shell (T_…, modules/capture/Capture.qml), dans sa langue ; sinon le français.
son=$1
shift
d=$(xdg-user-dir VIDEOS 2>/dev/null)
[ -n "$d" ] && [ "$d" != "$HOME" ] || d=$HOME/Videos
f="$d/Screencasts/${T_VIDEO_NOM:-Enregistrement d’écran du} $(date '+%Y-%m-%d %H-%M-%S').mp4"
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
code=$?
[ -s "$f" ] || exit 1
[ "$code" -eq 0 ] || exit "$code"   # le shell affiche l'échec
(
    a=$(notify-send -a "${T_APPLI:-Capture d’écran}" -i camera-video -A "default=${T_OUVRIR:-Ouvrir}" "${T_VIDEO:-Enregistrement d’écran effectué}" "${T_VIDEO_DOSSIER:-Enregistré dans} ${d##*/} › Screencasts")
    [ "$a" = default ] && xdg-open "$f"
) >/dev/null 2>&1 &
