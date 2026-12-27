pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Tokens du greeter : le sous-ensemble de ../Theme.qml dont ont besoin les composants partagés
// (Texte, ChampMotDePasse, VerrMaj, Icone, Bouton, BoutonRond, AnneauFocus), toujours en sombre.
// Les couleurs et le fond viennent du dossier thème, recopié par le shell à chaque changement
// (outils/greeter-sync.sh) : le greeter tourne sous l'utilisateur greetd, qui ne lit pas ~/.config.
Singleton {
    id: root

    readonly property string dossier: Quickshell.env("GREETER_THEME") || "/etc/greetd/shell-fedora-hyprland/theme"

    // profil.json : { accent, surAccent, panneau, fond, avatar, nom, identifiant, session, langue }
    property var profil: null

    readonly property bool shellClair: false
    readonly property color accent: profil?.accent ?? "#BB4F4F"
    readonly property color surAccent: profil?.surAccent ?? "#FFFFFF"
    readonly property color panneau: profil?.panneau ?? "#18232B"
    readonly property color panneauBordure: Qt.tint(panneau, Qt.rgba(1, 1, 1, 0.10))

    readonly property color texte: Qt.rgba(1, 1, 1, 0.92)
    readonly property color texteSecondaire: Qt.rgba(1, 1, 1, 0.72)
    readonly property color texteDiscret: Qt.rgba(1, 1, 1, 0.60)
    readonly property color inactif: Qt.rgba(1, 1, 1, 0.08)
    readonly property color bouton: Qt.rgba(1, 1, 1, 0.10)
    readonly property color survol: Qt.rgba(1, 1, 1, 0.06)
    readonly property color erreur: "#FF7B72"
    readonly property color temoin: "#FFA348"
    readonly property color ombre: Qt.rgba(0, 0, 0, 0.45)
    readonly property int ombreY: 20
    readonly property int ombreFlou: 50
    readonly property int hauteurPastille: 32
    readonly property int ecartHaut: 8

    readonly property string police: "Adwaita Sans"
    readonly property int poidsNormal: Font.Normal
    readonly property int poidsFort: Font.DemiBold
    readonly property QtObject taille: QtObject {
        readonly property int verrou: 120
        readonly property int titre: 28
        readonly property int dialogue: 18
        readonly property int libelle: 15
        readonly property int courant: 13
        readonly property int secondaire: 12
    }
    readonly property QtObject arrondi: QtObject {
        readonly property int bloc: 16
        readonly property int panneau: 20
    }
    function interieur(exterieur, marge) {
        return Math.max(exterieur - marge, 4);
    }
    readonly property QtObject espace: QtObject {
        readonly property int xs: 4
        readonly property int s: 8
        readonly property int m: 12
        readonly property int l: 16
        readonly property int xl: 24
    }
    readonly property QtObject centre: QtObject {
        readonly property int boutonRond: 36
    }
    readonly property int dureeOuvrir: 250
    readonly property int dureeFermer: 150
    readonly property int dureeEtat: 150
    readonly property int dureeRessort: 700
    readonly property int ressortPose: 400

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, c.a * a);
    }

    readonly property color fondRepli: "#3F6C7F"
    readonly property string fondEcran: profil?.fond ? "file://" + dossier + "/" + profil.fond : ""
    readonly property string avatar: profil?.avatar ? "file://" + dossier + "/" + profil.avatar : ""

    FileView {
        path: root.dossier + "/profil.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root.profil = JSON.parse(text());
            } catch (e) {
                console.warn("profil.json illisible :", e);
            }
        }
    }
}
