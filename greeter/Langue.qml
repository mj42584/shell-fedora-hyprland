pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Langue de l'écran de connexion : celle du shell, recopiée avec le thème (outils/greeter-sync.sh ; voir ../Langue.qml)
Singleton {
    readonly property string code: Theme.profil?.langue || "fr"
    readonly property var locale: Qt.locale(code)
    readonly property var textes: {
        try {
            return JSON.parse(fichier.text() || "{}");
        } catch (e) {
            console.warn("traduction.json illisible :", e);
            return {};
        }
    }

    function tr(texte, ...valeurs) {
        const t = textes[texte] || texte;
        return valeurs.length ? t.replace(/%(\d)/g, (m, n) => valeurs[n - 1] ?? m) : t;
    }
    function date(d, format) {
        return locale.toString(d, format);
    }
    function dateTitre(d, format) {
        const s = date(d, format);
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    FileView {
        id: fichier
        path: Theme.dossier + "/traduction.json"
        blockLoading: true
        printErrors: false
    }
}
