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
    // Panneau ouvert au survol : il se referme quand la souris s'en va (ouvert au clic, il reste)
    property bool parSurvol: false
    // Sous-page du centre de contrôle : "" | "wifi" | "bluetooth" | "energie" | "son" | "eteindre"
    property string page: ""
    onPanneauChanged: page = ""
    // Mode plein écran (Super+Z) : ni barre ni pastille ; elles reviennent au bord haut de l'écran. Non persisté.
    property bool pleinEcran: false

    readonly property bool pastille: Config.barre === "pastille"

    function basculer(nom, ecran) {
        if (panneau === nom && ecranPanneau === ecran)
            fermer();
        else
            ouvrir(nom, ecran, false);
    }

    function ouvrir(nom, ecran, survol) {
        lanceurOuvert = false;
        parSurvol = survol;
        ecranPanneau = ecran;
        panneau = nom;
    }

    function fermer() {
        panneau = "";
        parSurvol = false;
    }

    // Échap : d'abord la sous-page, puis le panneau
    function retour() {
        if (page !== "")
            page = "";
        else
            fermer();
    }

    function basculerBarre() {
        fermer();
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
        target: "pleinecran"
        function basculer(): void {
            root.pleinEcran = !root.pleinEcran;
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
        // Sous-page du centre de contrôle : wifi, bluetooth, energie, son, eteindre
        function page(nom: string): void {
            root.ouvrir("centre", Niri.ecranActif, false);
            root.page = nom;
        }
    }
}
