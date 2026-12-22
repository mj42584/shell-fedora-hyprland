pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Nom et avatar de l'utilisateur (comme GNOME : ~/.face, nom complet du compte)
Singleton {
    id: root
    readonly property string identifiant: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
    property string nom: identifiant
    // ~/.face s'il existe
    property string avatar: ""

    // Photo changée dans les paramètres : l'image est redemandée
    function relirePhoto() {
        avatar = "";
        lecture.running = true;
    }
    Process {
        id: lecture
        running: true
        command: ["test", "-f", Quickshell.env("HOME") + "/.face"]
        onExited: code => root.avatar = code === 0 ? "file://" + Quickshell.env("HOME") + "/.face" : ""
    }

    Process {
        running: true
        command: ["getent", "passwd", root.identifiant]
        stdout: StdioCollector {
            onStreamFinished: {
                const gecos = (text.split(":")[4] ?? "").split(",")[0];
                if (gecos)
                    root.nom = gecos;
            }
        }
    }
}
