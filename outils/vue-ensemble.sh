#!/bin/sh
# Vue d'ensemble (Super+O, coin actif) : compile hyprland-scroll-overview pour le Hyprland installé, puis le charge.
#   vue-ensemble.sh              au démarrage de Hyprland (shell-fedora-hyprland.lua) : recompile seul après une mise à jour de Hyprland
#   vue-ensemble.sh --compiler   compile seulement, sans session Hyprland (install.sh)
# Sans hyprpm : il demande une session ouverte et le mot de passe, et télécharge tout Hyprland. Ici, les en-têtes de hyprland-devel suffisent.
set -u
DEPOT=https://github.com/yayuuu/hyprland-scroll-overview
COMMIT=3f8df16649dc13ddf6015003f05c6739704f69d0   # essayé avec Hyprland 0.57.2 ; une version choisie, jamais la dernière sans l'avoir essayée

# Déjà installé par hyprpm : c'est lui qui s'en occupe
[ -d "/var/cache/hyprpm/$(id -un)/hyprland-scroll-overview" ] && exit 0

case ${LANG:-} in
    fr*) t_compile="Vue d'ensemble : compilation pour cette version de Hyprland, une minute ou deux…"
         t_echec="La vue d'ensemble (Super+O) n'a pas pu être préparée. Le reste marche. Détails :" ;;
    *) t_compile="Overview: building it for this version of Hyprland, a minute or two…"
       t_echec="The overview (Super+O) could not be prepared. Everything else works. Details:" ;;
esac
dire() { # icône de hyprctl notify, texte
    if [ "$mode" = --compiler ]; then echo "   $2"; else hyprctl notify "$1" 15000 0 "$2" >/dev/null; fi
}
mode=${1:-}

# Hyprland refuse un plugin compilé pour une autre version que lui, ou que ses bibliothèques : « abi » les dit toutes
abi=$(Hyprland --version-json 2>/dev/null | sed -n 's/.*"abiHash": *"\([^"]*\)".*/\1/p')
[ -n "$abi" ] || exit 1
hypr=${abi%%_*}
dossier=${XDG_DATA_HOME:-$HOME/.local/share}/shell-fedora-hyprland/vue-ensemble
plugin=$dossier/$(echo "$COMMIT" | cut -c1-12)-$abi.so
journal=$dossier/compilation.log

compiler() {
    grep -qs "$hypr" /usr/include/hyprland/src/version.h || { echo "hyprland-devel : absent, ou pas la version de Hyprland"; return 1; }
    git init -q "$tmp" && cd "$tmp" && git fetch -q --depth 1 "$DEPOT" "$COMMIT" && git checkout -q FETCH_HEAD || return 1
    # Un Hyprland plus ancien : la version que l'auteur du plugin indique pour lui
    ancien=$(sed -n "s/.*\"$hypr\", *\"\([0-9a-f]*\)\".*/\1/p" hyprpm.toml)
    if [ -n "$ancien" ]; then git fetch -q --depth 1 "$DEPOT" "$ancien" && git checkout -q FETCH_HEAD || return 1; fi
    # Raté pour cette version : inutile de recommencer à chaque connexion
    nice make all && [ -f scrolloverview.so ] || { touch "$plugin.echec"; return 1; }
    rm -f "$dossier"/*.so "$dossier"/*.echec
    mv scrolloverview.so "$plugin"
}

if [ ! -f "$plugin" ]; then
    [ -f "$plugin.echec" ] && [ "$mode" != --compiler ] && exit 1
    mkdir -p "$dossier"
    tmp=$(mktemp -d)
    dire 1 "$t_compile"
    (compiler) >"$journal" 2>&1
    rm -rf "$tmp"
    [ -f "$plugin" ] || { dire 3 "$t_echec $journal"; exit 1; }
fi
[ "$mode" = --compiler ] && exit

hyprctl plugin list | grep -q scrolloverview && exit
hyprctl plugin load "$plugin" >/dev/null
# Relit la config, pour les réglages du plugin : ils ne se posent qu'une fois qu'il est chargé
hyprctl plugin list | grep -q scrolloverview && hyprctl reload >/dev/null
