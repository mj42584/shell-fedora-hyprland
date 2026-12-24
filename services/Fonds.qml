pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Fonds d'écran : le contenu du dossier Wallpapers, le choix et les couleurs (matugen).
// Le fond est dessiné par le shell (modules/fond/Fond.qml), plus besoin de swaybg.
// Dans le lanceur, « fond d'écran » ou « wallpaper » ajoute une rubrique Wallpaper ; Ctrl+W applique.
Singleton {
    id: root

    readonly property string dossier: Config.dossierFonds.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    // Chemins des images du dossier (sous-dossiers compris), triés
    property list<string> images: []
    readonly property string actuel: Theme.fondEcran

    function actualiser() {
        liste.running = false;
        liste.running = true;
    }
    Process {
        id: liste
        // Le dossier passe par $1 : jamais interprété par le shell
        command: ["sh", "-c", "find -L \"$1\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' \\) 2>/dev/null | sort", "sh", root.dossier]
        stdout: StdioCollector {
            onStreamFinished: root.images = text.split("\n").filter(l => l)
        }
    }
    Component.onCompleted: actualiser()
    // Après la mise à jour de la commande, qui dépend aussi du dossier
    onDossierChanged: Qt.callLater(actualiser)

    // Le shell affiche le fond aussitôt (fondu), puis matugen recolore le shell et les applis
    function choisir(image) {
        if (!image || image === actuel)
            return;
        Config.fondEcran = image;
        recolorer();
    }
    function recolorer() {
        if (Config.couleursAuto && Config.commandeCouleurs.length > 0)
            Quickshell.execDetached(Config.commandeCouleurs.concat([Theme.fondEcran]));
    }

    // Mots qui font apparaître la rubrique Wallpaper du lanceur (début suffisant, sans accents ni casse)
    readonly property list<string> motsCles: ["fond d ecran", "fonds d ecran", "wallpaper", "wallpapers"]
    function demande(requete) {
        const q = requete.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[^a-z0-9]+/g, " ").trim();
        return q.length >= 4 && motsCles.some(m => m.startsWith(q) || q === m);
    }

    function decaler(pas) {
        if (images.length === 0)
            return;
        // Fond hors du dossier : la première image en avançant, la dernière en reculant
        const i = Math.max(images.indexOf(actuel), pas < 0 ? 0 : -1);
        choisir(images[(i + pas + images.length) % images.length]);
    }

    IpcHandler {
        target: "fond"
        function choisir(image: string): void {
            root.choisir(image.replace(/^~(?=\/|$)/, Quickshell.env("HOME")));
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
