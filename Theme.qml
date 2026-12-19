pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Tokens du shell (voir CLAUDE.md, section Tokens).
// Valeurs par défaut quand matugen n'a pas généré de couleurs
// (sinon : ~/.config/shell-fedora-niri/couleurs.json, voir matugen/).
Singleton {
    id: root

    // "sombre", "mixte" ou "clair", enregistré dans la config du shell.
    // Le bouton « Style sombre » du centre de contrôle passe de Sombre à Mixte ;
    // Clair se choisit dans les paramètres (comme GNOME) : "theme" dans config.json.
    readonly property string mode: ["sombre", "mixte", "clair"].includes(Config.theme) ? Config.theme : "sombre"

    // Le mixte a un shell identique au sombre ; seules les fenêtres sont claires.
    readonly property bool shellClair: mode === "clair"
    readonly property bool fenetresClaires: mode !== "sombre"

    // Bouton « Style sombre » : coché = Sombre, décoché = Mixte
    readonly property bool styleSombre: mode === "sombre"
    function basculerStyleSombre() {
        Config.theme = mode === "sombre" ? "mixte" : "sombre";
    }

    // Accent (un seul) ; l'urgent est l'accent
    readonly property var accents: ["#BB4F4F", "#3F6C7F", "#3584E4", "#94652A"]
    readonly property color accent: couleurs?.accent ?? Config.accent
    readonly property color urgent: accent
    readonly property color surAccent: couleurs?.surAccent ?? "#FFFFFF"
    // Partie flèche d'un bouton coché, un peu plus claire (85 % accent + 15 % blanc)
    readonly property color accentClair: Qt.tint(accent, Qt.rgba(1, 1, 1, 0.15))

    // Surfaces
    readonly property var _surfaces: shellClair ? couleurs?.clair : couleurs?.sombre
    // Même couleur que les panneaux (15 déc.) : un seul fond pour tout le shell
    readonly property color barre: panneau
    readonly property color barreBordure: shellClair ? Qt.rgba(0, 0, 0, 0.08) : "transparent"
    readonly property color panneau: _surfaces?.panneau ?? (shellClair ? "#F5F0E7" : "#18232B")
    // Opaque (le blanc 10 % ou le noir 8 % déjà mélangé au fond du panneau) : sinon la bordure de la
    // fenêtre active, juste dessous, se voit à travers le liseré
    readonly property color panneauBordure: Qt.tint(panneau, shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10))
    // Même couleur que les panneaux : la pastille ne change pas de teinte en s’ouvrant (15 déc.)
    readonly property color pastille: panneau
    readonly property color fenetre: fenetresClaires ? "#FFFFFF" : "#1B1C21"
    readonly property color fenetreSecondaire: fenetresClaires ? "#FAFAFB" : "#15161A"

    // Texte
    readonly property color texte: shellClair ? Qt.rgba(0, 0, 0, 0.87) : Qt.rgba(1, 1, 1, 0.92)
    readonly property color texteSecondaire: shellClair ? Qt.rgba(0, 0, 0, 0.60) : Qt.rgba(1, 1, 1, 0.72)
    readonly property color texteDiscret: shellClair ? Qt.rgba(0, 0, 0, 0.60) : Qt.rgba(1, 1, 1, 0.60)

    // Inactif (boutons décochés, pistes)
    readonly property color inactif: shellClair ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.08)

    // Détails du centre de contrôle (maquette « Centre-controle »)
    readonly property color bouton: shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color boutonSurvol: shellClair ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color fleche: shellClair ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color separateurInactif: shellClair ? Qt.rgba(0, 0, 0, 0.20) : Qt.rgba(1, 1, 1, 0.25)
    readonly property color carte: shellClair ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.08)
    readonly property color separateur: shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color piste: shellClair ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color survol: shellClair ? Qt.rgba(0, 0, 0, 0.05) : Qt.rgba(1, 1, 1, 0.06)
    // Zones de la barre (espaces, heure, pilule d'état) : survol, puis panneau ouvert
    readonly property color zoneSurvol: shellClair ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.1)
    readonly property color zoneOuverte: shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.16)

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
    // Arrondis concentriques (à la Apple) : un élément posé dans un autre suit sa courbe,
    // rayon intérieur = rayon extérieur − marge qui les sépare (4 au minimum).
    function interieur(exterieur, marge) {
        return Math.max(exterieur - marge, 4);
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
    readonly property int hauteurBarre: 28
    readonly property int hauteurPastille: 32
    // Écart entre la barre (ou la pastille) et les fenêtres, et entre le bord et la pastille
    readonly property int ecartHaut: 8

    // Centre de contrôle = réglages rapides de GNOME
    readonly property QtObject centre: QtObject {
        readonly property int largeur: 400
        readonly property int marge: 18
        // Posé au même retrait que l'anneau de focus (Niri) ou la bordure (Hyprland), dans le coin d'une fenêtre :
        // même rayon que lui (fenêtre + anneau = 16), sinon l'anneau dépasse du coin.
        readonly property int arrondi: root.arrondi.fenetre + Config.anneau
        readonly property int boutonRond: 36      // ligne système
        readonly property int colonnes: 2
        readonly property int ecart: 12
        readonly property int bouton: 48          // boutons pilule de la grille
        readonly property int icone: 16
        readonly property int piste: 4            // curseurs fins
        readonly property int poignee: 20
        readonly property int menuTitre: 20
        readonly property int separateur: 1
    }

    // Mouvement
    readonly property int dureeOuvrir: 250
    readonly property int dureeFermer: 150
    readonly property real echelleDepart: 0.96
    readonly property int decalageMax: 8
    readonly property real ressortRaideur: 170
    readonly property real ressortAmortissement: 20

    // Même couleur, opacité multipliée
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, c.a * a);
    }

    // Fond d'écran
    readonly property color fondRepli: "#3F6C7F"
    readonly property string fondEcran: Config.fondEcran || Quickshell.shellPath("design/fond-lune.jpg").toString().replace(/^file:\/\//, "")
    function source(chemin) {
        return chemin ? "file://" + chemin : "";
    }

    // Les fenêtres suivent : sombre = prefer-dark ; mixte et clair = fenêtres claires (comme GNOME)
    onFenetresClairesChanged: appliquerFenetres()
    Component.onCompleted: {
        fichierCouleurs.text(); // lecture bloquante : onLoaded s'exécute avant le premier affichage
        appliquerFenetres();
        niriAccentPlusTard.restart();
        dossiersAccent.restart();
    }

    // Dossiers de Papirus (Nautilus, lanceur) à la teinte la plus proche de l'accent (outils/dossiers-accent.py).
    // Attente de 2 s : au démarrage, l'accent par défaut précède celui de la palette matugen.
    onAccentChanged: dossiersAccent.restart()
    Timer {
        id: dossiersAccent
        interval: 2000
        onTriggered: Quickshell.execDetached(["python3", Quickshell.shellPath("outils/dossiers-accent.py"), root.accent.toString()])
    }
    // Greeter (écran de connexion) : même accent, même fond, recopiés là où l'utilisateur greetd peut les lire
    // (outils/greeter-sync.sh, sans effet tant que le greeter n'est pas installé).
    readonly property string signatureGreeter: [accent, surAccent, panneau, fondEcran].join("|")
    onSignatureGreeterChanged: greeterSync.restart()
    Timer {
        id: greeterSync
        interval: 3000
        onTriggered: Quickshell.execDetached([Quickshell.shellPath("outils/greeter-sync.sh"), root.accent.toString(), root.surAccent.toString(), root.panneau.toString(), root.fondEcran])
    }

    function appliquerFenetres() {
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", fenetresClaires ? "default" : "prefer-dark"]);
    }

    // Palette produite par matugen (null tant qu'aucune n'est générée)
    property var couleurs: null

    FileView {
        id: fichierCouleurs
        path: Config.dossier + "/couleurs.json"
        // Lu avant le premier affichage (text() dans Component.onCompleted) : on démarre avec les couleurs du dernier fond
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.couleurs = JSON.parse(text());
            } catch (e) {
                console.warn("couleurs.json illisible :", e);
                root.couleurs = null;
            }
        }
        onLoadFailed: root.couleurs = null
    }

    // Bordure de la fenêtre active (focus-ring de Niri) à la couleur de l'accent :
    // fichier inclus par config.kdl (include "../shell-fedora-niri/niri-accent.kdl"), rechargé à chaud par Niri.
    FileView {
        id: niriAccent
        path: Config.dossier + "/niri-accent.kdl"
        printErrors: false
        blockLoading: true
    }
    readonly property string texteNiriAccent: 'layout {\n    focus-ring {\n        active-color "' + accent.toString().toUpperCase() + '"\n    }\n    border {\n        active-color "' + accent.toString().toUpperCase() + '"\n    }\n}\n'
    // Écrit un peu plus tard : au rechargement, écrire tout de suite le défaut pouvait croiser le chargement
    // de couleurs.json et des fichiers, et le bon accent n'était plus réécrit.
    onTexteNiriAccentChanged: niriAccentPlusTard.restart()
    Timer {
        id: niriAccentPlusTard
        interval: 500
        onTriggered: root.ecrireNiriAccent()
    }
    function ecrireNiriAccent() {
        if (niriAccent.text() !== texteNiriAccent)
            niriAccent.setText(texteNiriAccent);
    }
}
