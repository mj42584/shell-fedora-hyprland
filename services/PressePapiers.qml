pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Historique du presse-papiers (onglet Presse-papiers de Super+V), façon Win+V de Windows 11.
// L'historique est celui de cliphist (wl-paste --watch cliphist store, lancé par hyprland.lua).
// Les éléments épinglés sont copiés dans ~/.local/state/shell-fedora-niri/epingles/ : ils survivent à « Tout effacer ».
Singleton {
    id: root

    readonly property string dossierEtat: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/shell-fedora-niri"
    readonly property string dossierEpingles: dossierEtat + "/epingles"
    // Miniatures des images de l'historique
    readonly property string dossierMiniatures: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/shell-fedora-niri/presse-papiers"

    // [{ id, ligne, apercu, image }] du plus récent au plus ancien
    property var historique: []
    // [{ fichier, apercu, image }] dans l'ordre où ils ont été épinglés
    readonly property var epingles: etat.epingles
    // Les miniatures sont écrites après la liste : les images les attendent
    property bool miniaturesPretes: false

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dossierEpingles, dossierMiniatures])

    function actualiser() {
        liste.running = false;
        liste.running = true;
    }
    Process {
        id: liste
        command: ["cliphist", "-preview-width", "300", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.historique = text.split("\n").filter(l => l).slice(0, 100).map(l => {
                    const i = l.indexOf("\t");
                    const apercu = l.slice(i + 1);
                    return { id: l.slice(0, i), ligne: l, apercu: apercu, image: /^\[\[ binary data .* (png|jpe?g|gif|bmp|webp)/.test(apercu) };
                });
                const images = root.historique.filter(e => e.image).map(e => e.id);
                root.miniaturesPretes = false;
                // Celles qui ne sont plus dans l'historique sont supprimées (outils/garder.sh)
                miniatures.command = ["sh", "-c", "d=$1; shift; for i; do [ -s \"$d/$i\" ] || cliphist decode \"$i\" > \"$d/$i\"; done; exec sh \"$0\" \"$d\" \"$@\"", Quickshell.shellPath("outils/garder.sh"), root.dossierMiniatures].concat(images);
                miniatures.running = true;
            }
        }
    }
    Process {
        id: miniatures
        onExited: root.miniaturesPretes = true
    }

    function miniature(e) {
        return e.fichier ?? (miniaturesPretes ? dossierMiniatures + "/" + e.id : "");
    }

    // Colle dans la fenêtre active : l'élément revient dans le presse-papiers, puis il est collé (wtype) une fois le focus rendu.
    // Texte : par Maj+Inser et dans les deux presse-papiers, comme les émojis (Glyphes.inserer), pour les terminaux. Image : Ctrl+V.
    function coller(e) {
        Etat.glyphes = "";
        const lire = e.fichier ? "cat \"$1\"" : "cliphist decode \"$1\"";
        const coller = e.image ? "; sleep 0.25; wtype -M ctrl v -m ctrl" : "; " + lire + " | wl-copy --primary; sleep 0.25; wtype -M shift -k Insert -m shift";
        Quickshell.execDetached(["sh", "-c", lire + " | wl-copy" + coller, "sh", e.fichier ?? e.id]);
    }
    function copier(e) {
        Etat.glyphes = "";
        Quickshell.execDetached(["sh", "-c", e.fichier ? "wl-copy < \"$1\"" : "cliphist decode \"$1\" | wl-copy", "sh", e.fichier ?? e.id]);
    }

    function supprimer(e) {
        if (e.fichier) {
            desepingler(e);
            return;
        }
        root.historique = root.historique.filter(x => x.id !== e.id);
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete; rm -f -- \"$2\"", "sh", e.ligne, dossierMiniatures + "/" + e.id]);
    }

    // Efface l'historique ; les éléments épinglés restent (comme Windows)
    function vider() {
        root.historique = [];
        Quickshell.execDetached(["sh", "-c", "cliphist wipe; exec sh \"$1\" \"$2\"", "sh", Quickshell.shellPath("outils/garder.sh"), dossierMiniatures]);
    }

    function epingler(e) {
        const fichier = dossierEpingles + "/" + Date.now();
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" > \"$2\"", "sh", e.id, fichier]);
        etat.epingles = etat.epingles.concat([{ fichier: fichier, apercu: e.apercu, image: e.image }]);
    }
    function desepingler(e) {
        etat.epingles = etat.epingles.filter(x => x.fichier !== e.fichier);
        Quickshell.execDetached(["rm", "-f", e.fichier]);
    }

    FileView {
        path: root.dossierEtat + "/epingles.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: erreur => {
            if (erreur === FileViewError.FileNotFound)
                writeAdapter();
        }
        JsonAdapter {
            id: etat
            property var epingles: []
        }
    }
}
