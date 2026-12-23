pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Icônes des applis dans le thème choisi (Config.icones). Celui de Quickshell est fixé à son lancement (Papirus-Dark, shell.qml) :
// les fichiers d'un autre thème viennent d'outils/apparence.py, et ce qu'il n'a pas reste en Papirus.
// Les symboles du shell (composants/Icone.qml) sont toujours en Papirus.
Singleton {
    id: root

    readonly property string defaut: "Papirus-Dark"
    readonly property string theme: Config.icones || defaut
    property var fichiers: ({})

    function chemin(nom, secours) {
        if (nom.startsWith("/"))
            return "file://" + nom;
        return fichiers[nom] ? "file://" + fichiers[nom] : Quickshell.iconPath(nom, secours);
    }

    // Les autres applis (GTK)
    function choisir(id) {
        Config.icones = id;
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", id]);
    }

    onThemeChanged: lire()
    Component.onCompleted: lire()
    function lire() {
        lecture.running = false;
        if (theme === defaut)
            fichiers = {};
        else
            lecture.running = true;
    }
    Process {
        id: lecture
        command: ["python3", Quickshell.shellPath("outils/apparence.py"), "icones", root.theme]
        stdout: StdioCollector {
            onStreamFinished: {
                // Interrompue par un autre choix : rien à lire
                if (text)
                    root.fichiers = JSON.parse(text);
            }
        }
    }
}
