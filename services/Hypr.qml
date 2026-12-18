pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs

// Hyprland (0.57, config en Lua) par le module natif de Quickshell.
// Même interface que Niri.qml : espaces au format de niri, écran actif, disposition clavier, actions.
// Les dispatchers sont en Lua depuis Hyprland 0.55 : « hl.dsp.… », envoyés tels quels par Hyprland.dispatch.
Singleton {
    id: root

    // [{ id, idx, output, is_active, is_focused }] ; espaces spéciaux (id < 0) exclus
    readonly property var espaces: Hyprland.workspaces.values.filter(w => w.id > 0).map(w => ({
        id: w.id,
        idx: w.id,
        output: w.monitor?.name ?? "",
        is_active: w.active,
        is_focused: w.focused
    }))
    readonly property string ecranActif: Hyprland.focusedMonitor?.name ?? ""

    // Nom xkb de la disposition active (« French (alt.) »…)
    property string nomDisposition: ""

    function espacesDe(sortie) {
        return espaces.filter(e => e.output === sortie).sort((a, b) => a.idx - b.idx);
    }

    function allerA(id) {
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })");
    }

    // Vue d'ensemble : plugin hyprland-scroll-overview (docs/hyprland.md)
    function vueEnsemble() {
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.plugin.scrolloverview.overview("toggle all")']);
    }

    function quitter() {
        Hyprland.dispatch("hl.dsp.exit()");
    }

    // Hyprland n'a pas d'outil de capture : grim + slurp, enregistrée comme celles de niri et copiée
    function capture() {
        Quickshell.execDetached(["sh", "-c", 'd="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"; mkdir -p "$d"; '
            + 'f="$d/Screenshot from $(date "+%Y-%m-%d %H-%M-%S").png"; g="$(slurp)" && grim -g "$g" "$f" && wl-copy < "$f"']);
    }

    // Bordure de la fenêtre active : réglée à chaud (et de nouveau après chaque rechargement de hyprland.lua)
    readonly property string accent: Theme.accent.toString()
    onAccentChanged: appliquerAccent()
    function appliquerAccent() {
        Quickshell.execDetached(["hyprctl", "eval", 'hl.config({ general = { col = { active_border = "rgb(' + accent.slice(1) + ')" } } })']);
    }

    Component.onCompleted: appliquerAccent()

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "activelayout")
                root.nomDisposition = ev.data.slice(ev.data.indexOf(",") + 1);
            else if (ev.name === "configreloaded")
                root.appliquerAccent();
        }
    }

    // Disposition au démarrage : celle du clavier principal
    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const claviers = JSON.parse(text).keyboards ?? [];
                    root.nomDisposition = (claviers.find(k => k.main) ?? claviers[0])?.active_keymap ?? "";
                } catch (e) {
                    console.warn("hyprctl devices illisible");
                }
            }
        }
    }
}
