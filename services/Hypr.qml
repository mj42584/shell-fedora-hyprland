pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs

// Hyprland (0.57, config en Lua) par le module natif de Quickshell.
// Espaces (champs is_active, output… repris de l'ancien service Niri), écran actif, disposition clavier, actions.
// Les dispatchers sont en Lua depuis Hyprland 0.55 : « hl.dsp.… », envoyés tels quels par Hyprland.dispatch.
Singleton {
    id: root

    // [{ id, idx, output, is_active, is_focused, vide }] ; espaces spéciaux (id < 0) exclus
    readonly property var espaces: Hyprland.workspaces.values.filter(w => w.id > 0).map(w => ({
        id: w.id,
        idx: w.id,
        output: w.monitor?.name ?? "",
        is_active: w.active,
        is_focused: w.focused,
        vide: w.toplevels.values.every(t => Compositeur.compagnon(t.wayland))
    }))
    readonly property string ecranActif: Hyprland.focusedMonitor?.name ?? ""

    // Nom xkb de la disposition active (« French (alt.) »…)
    property string nomDisposition: ""

    function espacesDe(sortie) {
        return espaces.filter(e => e.output === sortie).sort((a, b) => a.idx - b.idx);
    }

    // Vue d'ensemble : plugin hyprland-scroll-overview (docs/hyprland.md)
    function vueEnsemble() {
        Quickshell.execDetached(["hyprctl", "dispatch", 'hl.plugin.scrolloverview.overview("toggle all")']);
    }

    function allumerEcrans(oui) {
        Hyprland.dispatch('hl.dsp.dpms({ action = "' + (oui ? "enable" : "disable") + '" })');
    }

    function adresse(t) {
        const h = Hyprland.toplevels.values.find(h => h.wayland === t);
        return h?.address ? "0x" + h.address : "";
    }

    // Aller à une fenêtre. activate() change d'espace sans faire défiler jusqu'à elle (elle peut rester à moitié hors de l'écran) :
    // le focus demandé ensuite à Hyprland la montre en entier. Après activate() et non à sa place : seul, il passe
    // par la dernière fenêtre de l'espace, ce qui fausse l'ordre d'Alt+Tab.
    function activer(t) {
        t.activate();
        montrer.adresse = adresse(t);
        if (montrer.adresse)
            montrer.restart();
    }
    Timer {
        id: montrer
        property string adresse: ""
        interval: 50
        onTriggered: Hyprland.dispatch('hl.dsp.focus({ window = "address:' + adresse + '" })')
    }

    // Adresses des fenêtres au lancement du shell, de la dernière active à la plus ancienne (ordre d'Alt+Tab)
    property var historique: []
    Process {
        running: true
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.historique = JSON.parse(text).sort((a, b) => a.focusHistoryID - b.focusHistoryID).map(c => c.address);
                } catch (e) {
                    console.warn("hyprctl clients illisible");
                }
            }
        }
    }

    function quitter() {
        Hyprland.dispatch("hl.dsp.exit()");
    }

    // Bordure de la fenêtre active : réglée à chaud (et de nouveau après chaque rechargement de hyprland.lua)
    readonly property string accent: Theme.accent.toString()
    onAccentChanged: appliquerAccent()
    function appliquerAccent() {
        Quickshell.execDetached(["hyprctl", "eval", 'hl.config({ general = { col = { active_border = "rgb(' + accent.slice(1) + ')" } } })']);
    }

    // Curseur de la souris : Hyprland, les applis lancées ensuite, puis les applis GTK
    readonly property string curseur: Config.curseur ? Config.curseur + " " + Config.curseurTaille : ""
    onCurseurChanged: Qt.callLater(appliquerCurseur)
    function appliquerCurseur() {
        if (!curseur)
            return;
        const taille = String(Config.curseurTaille);
        Quickshell.execDetached(["hyprctl", "eval", "hl.env('XCURSOR_THEME', " + JSON.stringify(Config.curseur) + ", true) hl.env('XCURSOR_SIZE', '" + taille + "', true)"]);
        Quickshell.execDetached(["hyprctl", "setcursor", Config.curseur, taille]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", Config.curseur]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "cursor-size", taille]);
    }

    Component.onCompleted: {
        appliquerAccent();
        Qt.callLater(appliquerCurseur);
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (ev.name === "activelayout")
                root.nomDisposition = ev.data.slice(ev.data.indexOf(",") + 1);
            else if (ev.name === "configreloaded") {
                root.appliquerAccent();
                root.appliquerCurseur();
            }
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
