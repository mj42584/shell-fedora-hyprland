pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Luminosité de l'écran interne (brightnessctl). Absente sur un PC fixe : le curseur est alors masqué.
// Les touches luminosité de Hyprland appellent `qs -c shell-fedora-hyprland ipc call luminosite monter|baisser`,
// ce qui règle la valeur et affiche l'OSD.
Singleton {
    id: root

    property bool disponible: false
    property real niveau: 0     // 0 à 1

    signal change

    function regler(v) {
        v = Math.max(0.01, Math.min(1, v));
        niveau = v;
        // exec : remplace la commande en cours, la dernière valeur du geste passe toujours
        ecriture.exec(["brightnessctl", "--class=backlight", "--quiet", "set", Math.round(v * 100) + "%"]);
    }

    Process {
        id: ecriture
    }

    Process {
        id: lecture
        running: true
        // « appareil,classe,courant,pourcentage,max »
        command: ["brightnessctl", "--class=backlight", "-m", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = text.trim().split(",");
                root.disponible = c.length >= 5;
                if (root.disponible)
                    root.niveau = Number(c[2]) / Number(c[4]);
            }
        }
    }

    IpcHandler {
        target: "luminosite"
        function monter(): void {
            root.regler(root.niveau + 0.05);
            root.change();
        }
        function baisser(): void {
            root.regler(root.niveau - 0.05);
            root.change();
        }
    }
}
