pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Fonds d'écran : liste des images proposées, choix et couleurs (matugen).
// Le fond est dessiné par le shell (modules/fond/Fond.qml), plus besoin de swaybg.
Singleton {
    id: root

    property bool selecteurOuvert: false

    // Images trouvées dans Config.dossiersFonds (~ accepté), la lune du dépôt en tête
    readonly property string lune: Quickshell.shellPath("design/fond-lune.jpg").toString().replace(/^file:\/\//, "")
    property list<string> images: [lune]
    readonly property string actuel: Theme.fondEcran

    function chemin(d) {
        return d.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
    }

    function actualiser() {
        liste.running = false;
        liste.running = true;
    }
    Process {
        id: liste
        // Les noms de fichiers passent par $@ : jamais interprétés par le shell
        command: ["sh", "-c", "find -L \"$@\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' \\) 2>/dev/null | sort", "sh"].concat(Config.dossiersFonds.map(d => root.chemin(d)))
        stdout: StdioCollector {
            onStreamFinished: root.images = [root.lune].concat(text.split("\n").filter(l => l && l !== root.lune))
        }
    }
    Component.onCompleted: actualiser()
    Connections {
        target: Config
        function onDossiersFondsChanged() {
            root.actualiser();
        }
    }

    // Choisir un fond : le shell l'affiche aussitôt (fondu), puis matugen recolore le shell et les applis
    function choisir(image) {
        if (!image || image === actuel)
            return;
        Config.fondEcran = image === lune ? "" : image;
        if (Config.commandeCouleurs.length > 0)
            Quickshell.execDetached(Config.commandeCouleurs.concat([image]));
    }

    function decaler(pas) {
        const i = images.indexOf(actuel);
        choisir(images[(i + pas + images.length) % images.length]);
    }

    IpcHandler {
        target: "fond"
        function basculer(): void {
            Etat.fermer();
            Etat.lanceurOuvert = false;
            root.selecteurOuvert = !root.selecteurOuvert;
        }
        function choisir(image: string): void {
            root.choisir(root.chemin(image));
        }
        function suivant(): void {
            root.decaler(1);
        }
        function precedent(): void {
            root.decaler(-1);
        }
        function actuel(): string {
            return root.actuel;
        }
    }
}
