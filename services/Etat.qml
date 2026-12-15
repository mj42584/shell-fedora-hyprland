pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// État de l'interface : quel panneau est ouvert, et sur quel écran.
Singleton {
    id: root

    // "" | "centre" | "notifs"
    property string panneau: ""
    // Nom de l'écran (sortie) où le panneau a été ouvert
    property string ecranPanneau: ""
    property bool lanceurOuvert: false
    // "" | "eteindre" | "redemarrer"
    property string extinction: ""
    property bool verrouille: false

    readonly property bool pastille: Config.barre === "pastille"

    function basculer(nom, ecran) {
        if (panneau === nom && ecranPanneau === ecran) {
            fermer();
        } else {
            lanceurOuvert = false;
            ecranPanneau = ecran;
            panneau = nom;
        }
    }

    function fermer() {
        panneau = "";
    }

    function basculerBarre() {
        Config.barre = pastille ? "complete" : "pastille";
    }

    // Écran actif (focus Niri) ; repli sur le premier écran
    readonly property var ecranActif: Quickshell.screens.find(s => s.name === Niri.ecranActif) ?? Quickshell.screens[0] ?? null

    function lancer(commande) {
        Quickshell.execDetached(commande);
    }

    IpcHandler {
        target: "barre"
        function basculer(): void {
            root.basculerBarre();
        }
    }

    IpcHandler {
        target: "extinction"
        function eteindre(): void {
            root.fermer();
            root.extinction = "eteindre";
        }
        function redemarrer(): void {
            root.fermer();
            root.extinction = "redemarrer";
        }
    }

    IpcHandler {
        target: "panneau"
        function centre(): void {
            root.basculer("centre", Niri.ecranActif);
        }
        function notifications(): void {
            root.basculer("notifs", Niri.ecranActif);
        }
        function fermer(): void {
            root.fermer();
        }
    }
}
