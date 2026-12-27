pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Réglages persistés du shell, dans ~/.config/shell-fedora-niri/config.json.
// Le fichier est créé au premier lancement ; on peut l'éditer à la main (rechargé à chaud).
Singleton {
    id: root

    readonly property string dossier: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/shell-fedora-niri"

    // Langue du shell, un fichier de traductions/ ("fr", "en"…) ; "" = celle du système
    property alias langue: json.langue
    // Disposition du clavier et sa variante, « fr » ou « fr:oss » ; "" = celle de hyprland.lua, on n'y touche pas
    property alias clavier: json.clavier
    // "sombre", "mixte" ou "clair"
    property alias theme: json.theme
    // Couleurs personnalisées (`palette` vide) ; panneau : leur teinte, "" = celle d'origine.
    // L'accent sert aussi quand matugen n'a pas produit de palette
    property alias accent: json.accent
    property alias panneau: json.panneau
    // Thème d'icônes des applis ("" = Papirus-Dark) ; curseur de la souris ("" = celui de Hyprland, on n'y touche pas) et sa taille
    property alias icones: json.icones
    property alias curseur: json.curseur
    property alias curseurTaille: json.curseurTaille
    property alias nePasDeranger: json.nePasDeranger
    property alias eclairageNocturne: json.eclairageNocturne
    // Fond d'écran (bureau et verrouillage) ; vide = la lune du dépôt
    property alias fondEcran: json.fondEcran
    // Dossier listé dans la rubrique Wallpaper du lanceur (« fond d'écran » ou « wallpaper »)
    property alias dossierFonds: json.dossierFonds
    // Lancée avec le chemin de l'image à chaque changement de fond ; [] pour ne pas recolorer
    property alias commandeCouleurs: json.commandeCouleurs
    // Commandes externes (applis de paramètres, éclairage nocturne)
    property alias commandeParametres: json.commandeParametres
    property alias commandeParametresWifi: json.commandeParametresWifi
    property alias commandeParametresBluetooth: json.commandeParametresBluetooth
    property alias commandeParametresSon: json.commandeParametresSon
    property alias commandeParametresEnergie: json.commandeParametresEnergie
    property alias commandeEclairageNocturne: json.commandeEclairageNocturne
    property alias terminal: json.terminal
    // L'accent et les panneaux suivent le fond d'écran (matugen) ; sinon `palette`, un id de Theme.palettes ("" = personnalisées)
    property alias couleursAuto: json.couleursAuto
    property alias palette: json.palette
    // Plein écran : pastille cachée ; bordHaut : la souris au bord haut la fait revenir
    property alias pleinEcran: json.pleinEcran
    property alias bordHaut: json.bordHaut
    // La pastille s'ouvre au survol, après delaiSurvol ms
    property alias survol: json.survol
    property alias delaiSurvol: json.delaiSurvol
    // Et au clic gauche
    property alias clic: json.clic
    // Page de la pastille à l'ouverture : "auto", "notifs", "centre" ou "derniere"
    property alias pageOuverture: json.pageOuverture
    property alias dock: json.dock
    // "auto" (masqué) ou "toujours" (les fenêtres lui laissent la place)
    property alias dockMasque: json.dockMasque
    property alias dockTaille: json.dockTaille
    property alias dockPoints: json.dockPoints
    // "tous" ou "principal" (le premier écran)
    property alias dockEcrans: json.dockEcrans
    // Lanceur vide : la grille des applis, sinon le champ seul
    property alias lanceurGrille: json.lanceurGrille
    property alias lanceurDock: json.lanceurDock
    property alias lanceurSouvent: json.lanceurSouvent
    property alias lanceurCategories: json.lanceurCategories
    property alias lanceurTaille: json.lanceurTaille
    property alias chercherFichiers: json.chercherFichiers
    // Sources de recherche du lanceur (services/Sources.qml)
    property alias chercherCalcul: json.chercherCalcul
    property alias chercherWeb: json.chercherWeb
    property alias chercherFavoris: json.chercherFavoris
    property alias chercherActions: json.chercherActions
    property alias chercherParametres: json.chercherParametres
    property alias chercherFenetres: json.chercherFenetres
    property alias chercherCommandes: json.chercherCommandes
    property alias chercherFonds: json.chercherFonds
    // Adresse du moteur de recherche ; la requête s'ajoute à la fin
    property alias moteurWeb: json.moteurWeb
    // Bulles : durée en secondes ; "droite" ou "pastille" (centrées dessous)
    property alias dureeBulles: json.dureeBulles
    property alias positionBulles: json.positionBulles
    // Minutes sans rien toucher ; 0 = jamais
    property alias verrouMinutes: json.verrouMinutes
    property alias ecranMinutes: json.ecranMinutes
    property alias veilleMinutes: json.veilleMinutes
    property alias verrouAvantVeille: json.verrouAvantVeille
    // Écran de connexion : mêmes couleurs que le bureau ; session préchoisie (nom du fichier .desktop, "" = la dernière utilisée)
    property alias connexionSuit: json.connexionSuit
    property alias connexionSession: json.connexionSession
    // Mises à jour du shell : "jour", "semaine" ou "jamais" ; alerte "toutes", "testees" ou "jamais"
    property alias majVerifier: json.majVerifier
    property alias majAlerte: json.majAlerte

    // Les « gaps » du compositeur s'ajoutent sous la zone réservée par la pastille :
    // on les lit dans sa config pour garder 8 px entre la pastille et les fenêtres.
    // Hyprland place la bordure au bout de gaps_out : comptée pour que l'écart visible (fond d'écran) soit de 8 px jusqu'à elle.
    readonly property real gaps: gapsHypr + anneau
    readonly property real anneau: bordureHypr

    // hyprland.lua : general = { gaps_out = 12, border_size = 2 } (gaps_out en texte « 12 12 12 12 » : le haut d'abord)
    // shortcut: lu dans le fichier principal seulement ; passer par `hyprctl getoption` si la config est découpée.
    readonly property real gapsHypr: {
        const m = lua.text().match(/^\s*gaps_out\s*=\s*["{]?\s*([\d.]+)/m);
        return m ? parseFloat(m[1]) : 20; // 20 : valeur par défaut de Hyprland
    }
    readonly property real bordureHypr: {
        const m = lua.text().match(/^\s*border_size\s*=\s*([\d.]+)/m);
        return m ? parseFloat(m[1]) : 1; // 1 : valeur par défaut de Hyprland
    }
    FileView {
        id: lua
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr/hyprland.lua"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    // Lu avant le premier affichage : sinon le fond et le thème par défaut s'affichent un instant.
    // blockLoading ne bloque que text() / data() : il faut donc les appeler ici, le JsonAdapter suit aussitôt.
    Component.onCompleted: fichier.text()
    FileView {
        id: fichier
        path: root.dossier + "/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false // fichier absent au premier lancement : on le crée ci-dessous
        onFileChanged: reload()
        // Une seule écriture pour plusieurs réglages changés d'un coup : relire la première annulerait les suivants
        onAdapterUpdated: Qt.callLater(ecrire)
        function ecrire() {
            writeAdapter();
        }
        onLoadFailed: erreur => {
            if (erreur === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: json
            property string langue: ""
            property string clavier: ""
            property string theme: "sombre"
            property string accent: "#BB4F4F"
            property string panneau: ""
            property string icones: ""
            property string curseur: ""
            property int curseurTaille: 24
            property bool nePasDeranger: false
            property bool eclairageNocturne: false
            property string fondEcran: ""
            property string dossierFonds: "~/Pictures/Wallpapers"
            // matugen 4 refuse de choisir seul entre plusieurs couleurs sans terminal : on prend la dominante, comme avant
            property list<string> commandeCouleurs: ["matugen", "image", "--source-color-index", "0"]
            property list<string> commandeParametres: ["gnome-control-center"]
            property list<string> commandeParametresWifi: ["gnome-control-center", "wifi"]
            property list<string> commandeParametresBluetooth: ["gnome-control-center", "bluetooth"]
            property list<string> commandeParametresSon: ["gnome-control-center", "sound"]
            property list<string> commandeParametresEnergie: ["gnome-control-center", "power"]
            property list<string> commandeEclairageNocturne: ["gammastep", "-O", "4000"]
            property list<string> terminal: ["ptyxis", "--"]
            property bool couleursAuto: true
            property string palette: ""
            property bool pleinEcran: false
            property bool bordHaut: true
            property bool survol: true
            property int delaiSurvol: 400
            property bool clic: true
            property string pageOuverture: "auto"
            property bool dock: true
            property string dockMasque: "auto"
            property int dockTaille: 36
            property bool dockPoints: true
            property string dockEcrans: "tous"
            property bool lanceurGrille: true
            property bool lanceurDock: true
            property bool lanceurSouvent: true
            property bool lanceurCategories: true
            property int lanceurTaille: 48
            property bool chercherFichiers: true
            property bool chercherCalcul: true
            property bool chercherWeb: true
            property bool chercherFavoris: true
            property bool chercherActions: true
            property bool chercherParametres: true
            property bool chercherFenetres: true
            property bool chercherCommandes: true
            property bool chercherFonds: true
            property string moteurWeb: "https://www.google.com/search?q="
            property int dureeBulles: 5
            property string positionBulles: "droite"
            property int verrouMinutes: 5
            property int ecranMinutes: 10
            property int veilleMinutes: 0
            property bool verrouAvantVeille: true
            property bool connexionSuit: true
            property string connexionSession: ""
            property string majVerifier: "jour"
            property string majAlerte: "toutes"
        }
    }
}
