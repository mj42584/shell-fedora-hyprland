import QtQuick
import Quickshell.Io

// État de Verr. Maj : QML ne le donne pas ; on demande à Hyprland celui du clavier principal (les LED de /sys
// ne suffisent pas : un second clavier, virtuel par exemple, peut garder la sienne allumée).
Process {
    id: root
    property bool actif: false

    function lire() {
        running = true;
    }
    // L'état change après la touche : on le relit au relâchement, un peu plus tard
    function relire() {
        attente.restart();
    }
    readonly property Timer attente: Timer {
        interval: 30
        onTriggered: root.lire()
    }

    command: ["hyprctl", "devices", "-j"]
    stdout: StdioCollector {
        onStreamFinished: {
            try {
                const claviers = JSON.parse(text).keyboards ?? [];
                root.actif = !!(claviers.find(c => c.main) ?? claviers[0])?.capsLock;
            } catch (e) {
                root.actif = false;
            }
        }
    }
}
