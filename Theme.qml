pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Tokens du shell (voir CLAUDE.md, section Tokens).
// Valeurs par défaut quand matugen n'a pas généré de couleurs
// (sinon : ~/.config/shell-fedora-hyprland/couleurs.json, voir matugen/).
Singleton {
    id: root

    // "sombre", "mixte" ou "clair", enregistré dans la config du shell.
    // Le bouton « Style sombre » des réglages rapides passe de Sombre à Mixte ;
    // Clair se choisit dans les paramètres du shell.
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
    readonly property var couleurs: Config.couleursAuto ? palette : palettes.find(p => p.id === Config.palette) ?? perso
    // Palettes prêtes, de la même forme que couleurs.json
    readonly property var palettes: [
        ["corail", Langue.tr("Corail"), "#BB4F4F", "#18232B", "#F5F0E7"],
        ["petrole", Langue.tr("Pétrole"), "#3F6C7F", "#16242B", "#EAF1F3"],
        ["bleu", Langue.tr("Bleu"), "#2B6FC7", "#171F2E", "#EBF0F8"],
        ["ocre", Langue.tr("Ocre"), "#94652A", "#28211A", "#F6EFE3"],
        ["foret", Langue.tr("Forêt"), "#3E7A52", "#18251D", "#EBF3EC"],
        ["prune", Langue.tr("Prune"), "#8A4F8F", "#261B29", "#F5ECF5"],
        ["rose", Langue.tr("Rose"), "#B84A78", "#2A1A22", "#FAECF1"],
        ["ardoise", Langue.tr("Ardoise"), "#5B6472", "#1E2126", "#EEF0F2"]
    ].map(([id, nom, accent, sombre, clair]) => ({ id: id, nom: nom, accent: accent, sombre: { panneau: sombre }, clair: { panneau: clair } }))
    // Couleurs personnalisées : la teinte des panneaux est gardée assez sombre (ou assez claire) pour que le texte reste lisible
    readonly property var perso: {
        const a = Qt.color(Config.accent);
        const p = Config.panneau ? Qt.color(Config.panneau) : null;
        const fond = l => p ? { panneau: Qt.hsla(Math.max(0, p.hslHue), p.hslSaturation, l, 1) } : null;
        return {
            accent: a,
            surAccent: 0.299 * a.r + 0.587 * a.g + 0.114 * a.b > 0.6 ? "#1B1C21" : "#FFFFFF",
            sombre: fond(Math.min(p?.hslLightness ?? 0, 0.2)),
            clair: fond(Math.max(p?.hslLightness ?? 0, 0.93))
        };
    }
    readonly property color accent: couleurs?.accent ?? Config.accent
    readonly property color urgent: accent
    readonly property color surAccent: couleurs?.surAccent ?? "#FFFFFF"
    // Partie flèche d'un bouton coché, un peu plus claire (85 % accent + 15 % blanc)
    readonly property color accentClair: Qt.tint(accent, Qt.rgba(1, 1, 1, 0.15))

    // Surfaces
    function fondPanneau(clair) {
        return clair ? couleurs?.clair?.panneau ?? "#F5F0E7" : couleurs?.sombre?.panneau ?? "#18232B";
    }
    readonly property color panneau: fondPanneau(shellClair)
    // Opaque (le blanc 10 % ou le noir 8 % déjà mélangé au fond du panneau) : sinon la bordure de la
    // fenêtre active, juste dessous, se voit à travers le liseré
    readonly property color panneauBordure: Qt.tint(panneau, shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10))
    readonly property color fenetre: fenetresClaires ? "#FFFFFF" : "#1B1C21"
    readonly property color fenetreSecondaire: fenetresClaires ? "#FAFAFB" : "#15161A"

    // Texte
    readonly property color texte: shellClair ? Qt.rgba(0, 0, 0, 0.87) : Qt.rgba(1, 1, 1, 0.92)
    readonly property color texteSecondaire: shellClair ? Qt.rgba(0, 0, 0, 0.60) : Qt.rgba(1, 1, 1, 0.72)
    readonly property color texteDiscret: shellClair ? Qt.rgba(0, 0, 0, 0.60) : Qt.rgba(1, 1, 1, 0.60)

    // Inactif (boutons décochés, pistes)
    readonly property color inactif: shellClair ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.08)

    // Boutons, cartes, pistes
    readonly property color bouton: shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color boutonSurvol: shellClair ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color fleche: shellClair ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color separateurInactif: shellClair ? Qt.rgba(0, 0, 0, 0.20) : Qt.rgba(1, 1, 1, 0.25)
    readonly property color carte: shellClair ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.08)
    readonly property color separateur: shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.10)
    readonly property color piste: shellClair ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color survol: shellClair ? Qt.rgba(0, 0, 0, 0.05) : Qt.rgba(1, 1, 1, 0.06)
    // Zones cliquables sans fond (dock, œil du mot de passe) : survol, puis menu ouvert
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
        readonly property int fenetre: 12
        readonly property int bloc: 16        // blocs, sous-menus
        readonly property int panneau: 20
        readonly property int pilule: 9999    // boutons des réglages rapides, pastille, champs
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
    readonly property int hauteurPastille: 32
    // Écart entre le bord et la pastille, et entre elle et les fenêtres
    readonly property int ecartHaut: 8

    // Pastille ouverte, et ses réglages rapides (GNOME)
    readonly property QtObject centre: QtObject {
        readonly property int largeur: 400
        readonly property int marge: 18
        readonly property int boutonRond: 36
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
    readonly property int dureeOuvrir: 250    // apparaître, glisser (Fondu, Anim)
    readonly property int dureeFermer: 150    // disparaître
    readonly property int dureeEtat: 150      // survol, coché, jauge (AnimCouleur)
    readonly property int dureeRessort: 700   // la pastille change de forme (Ressort)
    readonly property int ressortPose: 400    // elle a pris sa forme : on peut enchaîner
    readonly property int dureeLente: 600     // page qui s'aimante, pulsation, changement de fond
    readonly property int delaiInfobulle: 500 // survol avant qu'une infobulle apparaisse
    readonly property int delaiAltTab: 150    // Alt gardé enfoncé avant que le sélecteur de tâches se montre
    readonly property real echelleDepart: 0.96
    readonly property int decalageMax: 8

    // Même couleur, opacité multipliée
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, c.a * a);
    }

    // Fond d'écran
    readonly property color fondRepli: "#3F6C7F"
    readonly property string fondDefaut: Quickshell.shellPath("design/fond-lune.jpg").toString().replace(/^file:\/\//, "")
    readonly property string fondEcran: Config.fondEcran || fondDefaut
    function source(chemin) {
        return chemin ? "file://" + chemin : "";
    }
    // Copie du fond à la taille d'un écran, faite par modules/fond/Fond.qml (décodée bien plus vite que l'original)
    readonly property string dossierCopiesFond: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/shell-fedora-hyprland/fond"
    function copieFond(ecran) {
        const s = source(fondEcran);
        return s && ecran ? "file://" + dossierCopiesFond + "/" + Qt.md5(s + "|" + ecran) + ".jpg" : "";
    }

    // Les fenêtres suivent : sombre = prefer-dark ; mixte et clair = fenêtres claires (comme GNOME)
    onFenetresClairesChanged: appliquerFenetres()
    Component.onCompleted: {
        fichierCouleurs.text(); // lecture bloquante : onLoaded s'exécute avant le premier affichage
        appliquerFenetres();
        dossiersAccent.restart();
        greeterSync.restart();
        kittySync.restart();
    }

    // Dossiers de Papirus (Nautilus, lanceur) à la teinte la plus proche de l'accent (outils/dossiers-accent.py).
    // Attente de 2 s : au démarrage, l'accent par défaut précède celui de la palette matugen.
    onAccentChanged: dossiersAccent.restart()
    Timer {
        id: dossiersAccent
        interval: 2000
        onTriggered: Quickshell.execDetached(["python3", Quickshell.shellPath("outils/dossiers-accent.py"), root.accent.toString()])
    }
    // Kitty : fond des panneaux (toujours sombre), accent et onglets en pilules, invite starship (outils/kitty.py), dans les fenêtres déjà ouvertes aussi
    readonly property var kitty: [accent, surAccent, fondPanneau(false)].map(String)
    readonly property string signatureKitty: kitty.join("|")
    onSignatureKittyChanged: kittySync.restart()
    Timer {
        id: kittySync
        interval: 2000
        onTriggered: Quickshell.execDetached(["python3", Quickshell.shellPath("outils/kitty.py")].concat(root.kitty))
    }
    // Greeter (écran de connexion) : même accent, même fond, même curseur, recopiés là où l'utilisateur greetd peut les lire
    // (outils/greeter-sync.sh, sans effet tant que le greeter n'est pas installé).
    readonly property var greeter: (Config.connexionSuit ? [accent, surAccent, fondPanneau(false), fondEcran, Config.connexionSession, Config.curseur, Config.curseurTaille, Langue.code] : ["#BB4F4F", "#FFFFFF", "#18232B", fondDefaut, Config.connexionSession, "", 24, Langue.code]).map(String)
    readonly property string signatureGreeter: greeter.join("|")
    onSignatureGreeterChanged: greeterSync.restart()
    Timer {
        id: greeterSync
        interval: 3000
        onTriggered: Quickshell.execDetached([Quickshell.shellPath("outils/greeter-sync.sh")].concat(root.greeter))
    }
    // La photo du compte a changé
    function synchroniserGreeter() {
        greeterSync.restart();
    }

    function appliquerFenetres() {
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", fenetresClaires ? "default" : "prefer-dark"]);
    }

    // Palette produite par matugen (null tant qu'aucune n'est générée)
    property var palette: null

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
                root.palette = JSON.parse(text());
            } catch (e) {
                console.warn("couleurs.json illisible :", e);
                root.palette = null;
            }
        }
        onLoadFailed: root.palette = null
    }
}
