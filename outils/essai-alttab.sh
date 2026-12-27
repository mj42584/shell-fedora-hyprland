#!/usr/bin/env bash
# Essai d'Alt+Tab dans un Hyprland imbriqué (une fenêtre), avec quatre terminaux sur deux espaces : le focus et l'ordre
# doivent suivre, et la fenêtre choisie doit être en entier à l'écran. Rien n'est changé dans la session ni dans les réglages.
#   outils/essai-alttab.sh [dossier du shell]     TERMINAL=foot pour autre chose que kitty
set -u
depot="$(cd "${1:-$(dirname "$0")/..}" && pwd)"
terminal="${TERMINAL:-kitty}"
case "$terminal" in foot) classe=--app-id ;; *) classe=--class ;; esac
tmp="$(mktemp -d)"
pids=()
imbrique=""
trap 'kill "${pids[@]}" 2>/dev/null; sleep 0.5; kill -9 "${pids[@]}" 2>/dev/null; rm -rf "$tmp"; [ -z "$imbrique" ] || rm -rf "$XDG_RUNTIME_DIR/hypr/$imbrique"' EXIT INT TERM

# Le shell réduit au sélecteur ; ces deux scripts écrivent hors du dossier temporaire
mkdir "$tmp/shell" "$tmp/home"
cp -r "$depot"/{*.qml,composants,modules,services,outils,design} "$tmp/shell/"
printf '' > "$tmp/shell/outils/dossiers-accent.py"
printf '#!/bin/sh\n' > "$tmp/shell/outils/greeter-sync.sh"
cat > "$tmp/shell/shell.qml" <<'EOF'
import Quickshell
import Quickshell.Io
import qs.modules.alttab
ShellRoot {
    Selecteur { id: s }
    IpcHandler {
        target: "essai"
        function tab(): void { s.changerAppli(1); }
        function valider(): void { s.valider(); }
    }
}
EOF
cat > "$tmp/hyprland.lua" <<'EOF'
hl.config({
    general   = { layout = "scrolling" },
    scrolling = { column_width = 0.75, focus_fit_method = 1 },
    input     = { follow_mouse = 2 },
    cursor    = { no_warps = true },
    misc      = { disable_hyprland_logo = true, disable_splash_rendering = true },
})
hl.layer_rule({ name = "sans-anim", match = { namespace = "^shell-fedora-hyprland-" }, no_anim = true })
EOF

avant="$(ls "$XDG_RUNTIME_DIR/hypr")"
# Sinon il remplacerait WAYLAND_DISPLAY et les autres variables de la vraie session dans systemd
HYPRLAND_NO_SD_VARS=1 Hyprland -c "$tmp/hyprland.lua" >"$tmp/hyprland.log" 2>&1 &
pids+=($!)
for _ in $(seq 50); do
    sleep 0.2
    HYPRLAND_INSTANCE_SIGNATURE="$(comm -13 <(sort <<<"$avant") <(ls "$XDG_RUNTIME_DIR/hypr" | sort) | head -1)"
    [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && [ -e "$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/hyprland.lock" ] && break
done
# Sans cette garde, les commandes suivantes partiraient dans la vraie session
[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] || { echo "Hyprland imbriqué non lancé :"; tail -5 "$tmp/hyprland.log"; exit 2; }
sleep 1
WAYLAND_DISPLAY="$(sed -n 2p "$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/hyprland.lock")"
export HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY
imbrique="$HYPRLAND_INSTANCE_SIGNATURE"
export GSETTINGS_BACKEND=memory XDG_CONFIG_HOME="$tmp/home/config" XDG_STATE_HOME="$tmp/home/state" XDG_CACHE_HOME="$tmp/home/cache"

for f in "a 1" "b 1" "c 2" "d 2"; do
    set -- $f
    hyprctl dispatch "hl.dsp.focus({ workspace = \"$2\" })" >/dev/null
    "$terminal" $classe "essai-$1" sleep 300 >/dev/null 2>&1 &
    pids+=($!)
    sleep 1.2
done
qs -p "$tmp/shell" >"$tmp/qs.log" 2>&1 &
pids+=($!)
sleep 3

ordre=(d c b a)   # de la dernière active à la plus ancienne
echecs=0
# Nombre d'appuis sur Tab à chaque fois ; la moitié change d'espace
for n in 1 1 2 1 2 3 1 3 2 1 3 3; do
    for _ in $(seq "$n"); do qs -p "$tmp/shell" ipc call essai tab; done
    qs -p "$tmp/shell" ipc call essai valider
    sleep 1.2
    voulu="${ordre[$n]}"
    ordre=("$voulu" "${ordre[@]:0:$n}" "${ordre[@]:$((n + 1))}")
    etat="$(python3 - "$voulu" <<'EOF'
import json, subprocess, sys
lire = lambda quoi: json.loads(subprocess.run(["hyprctl", quoi, "-j"], capture_output=True, text=True).stdout)
f, m = lire("activewindow"), lire("monitors")[0]
ok = f.get("class") == "essai-" + sys.argv[1]
x = f.get("at", [0])[0] - m["x"]
visible = x >= 0 and x + f.get("size", [0])[0] <= m["width"] / m["scale"] + 1
print("ok" if ok and visible else "ÉCHEC", "active", f.get("class"), "| en entier" if visible else "| coupée, x = %d" % x)
EOF
)"
    echo "Tab × $n, attendu essai-$voulu : $etat"
    [[ "$etat" == ok* ]] || echecs=$((echecs + 1))
done
grep -E 'ERROR|TypeError|ReferenceError|Selecteur|Hypr.qml' "$tmp/qs.log"
echo "$echecs échec(s)"
[ "$echecs" = 0 ]
