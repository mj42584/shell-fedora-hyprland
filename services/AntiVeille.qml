pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Anti-veille, inspiré de l'extension GNOME Caffeine : tant qu'il est actif, ni verrouillage
// automatique (voir modules/verrou/Verrou.qml) ni mise en veille automatique
// (verrou « idle » de logind). La veille demandée à la main (bouton, capot) reste possible, comme avec Caffeine.
// Non enregistré : il repart désactivé à chaque session.
Singleton {
    id: root

    property bool actif: false
    // Fin prévue (ms depuis l'époque) ; 0 = jusqu'à désactivation
    property real fin: 0
    // Durée choisie (minutes ; 0 = jusqu'à désactivation), cochée dans la sous-page
    property int minutes: 0
    // Mis à jour chaque minute pour le sous-titre de la tuile
    property real maintenant: Date.now()

    // Comme le menu minuteur de Caffeine
    readonly property var durees: [
        { nom: "Jusqu’à désactivation", minutes: 0 },
        { nom: "30 minutes", minutes: 30 },
        { nom: "1 heure", minutes: 60 },
        { nom: "2 heures", minutes: 120 }
    ]

    readonly property string sousTitre: {
        if (!actif)
            return "";
        if (fin === 0)
            return "Activé";
        const reste = Math.max(1, Math.ceil((fin - maintenant) / 60000));
        return reste >= 60 ? Math.floor(reste / 60) + " h " + String(reste % 60).padStart(2, "0") : reste + " min";
    }

    function activer(minutes) {
        root.minutes = minutes;
        fin = minutes > 0 ? Date.now() + minutes * 60000 : 0;
        maintenant = Date.now();
        actif = true;
    }
    function desactiver() {
        actif = false;
        fin = 0;
    }
    function basculer() {
        actif ? desactiver() : activer(0);
    }

    Process {
        running: root.actif
        // setpriv : il s'arrête avec le shell, même si celui-ci est tué
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=idle", "--who=shell-fedora-niri", "--why=Anti-veille", "--mode=block", "sleep", "infinity"]
    }

    Timer {
        running: root.actif && root.fin > 0
        interval: Math.max(0, root.fin - Date.now())
        onTriggered: root.desactiver()
    }
    Timer {
        running: root.actif && root.fin > 0
        interval: 60000
        repeat: true
        onTriggered: root.maintenant = Date.now()
    }

    IpcHandler {
        target: "antiveille"
        function basculer(): void {
            root.basculer();
        }
        // Minutes ; 0 = jusqu'à désactivation
        function activer(minutes: int): void {
            root.activer(minutes);
        }
        function desactiver(): void {
            root.desactiver();
        }
    }
}
