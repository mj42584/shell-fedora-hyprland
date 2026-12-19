pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Réglages persistés du shell, dans ~/.config/shell-fedora-niri/config.json.
// Le fichier est créé au premier lancement ; on peut l'éditer à la main (rechargé à chaud).
Singleton {
    id: root

    readonly property string dossier: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/shell-fedora-niri"

    // "complete" ou "pastille" (clic sur l'heure, ou sur la pastille)
    property alias barre: json.barre
    // "sombre", "mixte" ou "clair"
    property alias theme: json.theme
    // Accent quand matugen n'a pas produit de palette
    property alias accent: json.accent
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

    // Les « gaps » du compositeur s'ajoutent sous la zone réservée par la barre :
    // on les lit dans sa config pour garder 8 px entre la barre (ou la pastille) et les fenêtres.
    readonly property bool hyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""
    // Niri dessine l'anneau de focus hors de la fenêtre, dans les gaps ; Hyprland place la bordure
    // au bout de gaps_out. Comptée dans les deux pour que l'écart visible (fond d'écran) soit de 8 px jusqu'à elle.
    readonly property real gaps: hyprland ? gapsHypr + anneau : gapsNiri
    readonly property real anneau: hyprland ? bordureHypr : anneauNiri

    readonly property real gapsNiri: {
        const m = kdl.text().match(/^\s*gaps\s+([\d.]+)/m);
        return m ? parseFloat(m[1]) : 16; // 16 : valeur par défaut de Niri
    }
    readonly property real anneauNiri: {
        const bloc = kdl.text().match(/focus-ring\s*\{([^}]*)\}/)?.[1] ?? "";
        if (/^\s*off\s*$/m.test(bloc))
            return 0;
        const m = bloc.match(/^\s*width\s+([\d.]+)/m);
        return m ? parseFloat(m[1]) : 4; // 4 : valeur par défaut de Niri
    }
    FileView {
        id: kdl
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/niri/config.kdl"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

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

    // Lu avant le premier affichage : sinon le fond, le thème et la barre par défaut s'affichent un instant.
    // blockLoading ne bloque que text() / data() : il faut donc les appeler ici, le JsonAdapter suit aussitôt.
    Component.onCompleted: fichier.text()
    FileView {
        id: fichier
        path: root.dossier + "/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false // fichier absent au premier lancement : on le crée ci-dessous
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: erreur => {
            if (erreur === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: json
            property string barre: "complete"
            property string theme: "sombre"
            property string accent: "#BB4F4F"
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
        }
    }
}
