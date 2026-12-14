pragma Singleton

import QtQuick
import Quickshell

// Tokens du shell (voir CLAUDE.md, section Tokens).
// Valeurs par défaut quand matugen n'a pas généré de palette.
Singleton {
    id: root

    // "sombre", "mixte" ou "clair".
    // Le bouton « Style sombre » du centre de contrôle passe de Sombre à Mixte ;
    // Clair se choisit dans les paramètres (comme GNOME).
    property string mode: "sombre"

    // Le mixte a un shell identique au sombre ; seules les fenêtres sont claires.
    readonly property bool shellClair: mode === "clair"
    readonly property bool fenetresClaires: mode !== "sombre"

    // Bouton « Style sombre » : coché = Sombre, décoché = Mixte
    readonly property bool styleSombre: mode === "sombre"
    function basculerStyleSombre() {
        mode = mode === "sombre" ? "mixte" : "sombre";
    }

    // Accent (un seul) ; l'urgent est l'accent
    readonly property var accents: ["#BB4F4F", "#3F6C7F", "#3584E4", "#94652A"]
    property color accent: accents[0]
    readonly property color urgent: accent
    readonly property color surAccent: "#FFFFFF"

    // Surfaces
    readonly property color barre: shellClair ? "#F5F0E7" : "#0B1216"
    readonly property color barreBordure: shellClair ? Qt.rgba(0, 0, 0, 0.08) : "transparent"
    readonly property color panneau: shellClair ? "#F5F0E7" : "#18232B"
    readonly property color panneauBordure: shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color pastille: shellClair ? "#FFFFFF" : "#000000"
    readonly property color fenetre: fenetresClaires ? "#FFFFFF" : "#1B1C21"
    readonly property color fenetreSecondaire: fenetresClaires ? "#FAFAFB" : "#15161A"

    // Texte
    readonly property color texte: shellClair ? Qt.rgba(0, 0, 0, 0.87) : Qt.rgba(1, 1, 1, 0.92)
    readonly property color texteSecondaire: shellClair ? Qt.rgba(0, 0, 0, 0.60) : Qt.rgba(1, 1, 1, 0.72)
    readonly property color texteDiscret: shellClair ? Qt.rgba(0, 0, 0, 0.60) : Qt.rgba(1, 1, 1, 0.60)

    // Inactif (boutons décochés, pistes)
    readonly property color inactif: shellClair ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.08)

    // Témoins de confidentialité
    readonly property color temoin: shellClair ? "#C64600" : "#FFA348"
    readonly property color temoinFond: shellClair ? Qt.rgba(1, 0.47, 0, 0.14) : Qt.rgba(1, 0.47, 0, 0.18)

    // Erreur mot de passe
    readonly property color erreur: shellClair ? "#C01C28" : "#FF7B72"

    // Ombre panneau : décalage 0, 20 ; flou 50
    readonly property int ombreY: 20
    readonly property int ombreFlou: 50
    readonly property color ombre: Qt.rgba(0, 0, 0, shellClair ? 0.18 : 0.45)

    // Polices
    readonly property string police: "Adwaita Sans"
    readonly property string policeMono: "Adwaita Mono"
    readonly property int poidsNormal: Font.Normal      // 400
    readonly property int poidsFort: Font.DemiBold      // 600
    readonly property QtObject taille: QtObject {
        readonly property int verrou: 120
        readonly property int titre: 28
        readonly property int dialogue: 18
        readonly property int libelle: 15
        readonly property int courant: 13
        readonly property int secondaire: 12
    }

    // Arrondis
    readonly property QtObject arrondi: QtObject {
        readonly property int menu: 10
        readonly property int fenetre: 12
        readonly property int bloc: 16        // blocs, sous-menus
        readonly property int panneau: 20
        readonly property int pilule: 9999    // boutons du centre de contrôle, pilule d'état, pastille, champs
    }

    // Espacements (grille de 4 px)
    readonly property QtObject espace: QtObject {
        readonly property int xs: 4
        readonly property int s: 8
        readonly property int m: 12
        readonly property int l: 16
        readonly property int xl: 24
    }

    // Hauteurs
    readonly property int hauteurBarre: 32

    // Centre de contrôle = réglages rapides de GNOME
    readonly property QtObject centre: QtObject {
        readonly property int largeur: 400
        readonly property int marge: 18
        readonly property int arrondi: 28
        readonly property int boutonRond: 36      // ligne système
        readonly property int colonnes: 2
        readonly property int ecart: 12
        readonly property int bouton: 48          // boutons pilule de la grille
        readonly property int icone: 16
        readonly property int piste: 4            // curseurs fins
        readonly property int poignee: 20
        readonly property int menuArrondi: 24
        readonly property int menuTitre: 20
        readonly property int menuLigne: 36
        readonly property int separateur: 1
    }

    // Mouvement
    readonly property int dureeOuvrir: 250
    readonly property int dureeFermer: 150
    readonly property real echelleDepart: 0.96
    readonly property int decalageMax: 8
    readonly property real ressortRaideur: 170
    readonly property real ressortAmortissement: 20

    // Fond d'écran
    readonly property color fondRepli: "#3F6C7F"
}
