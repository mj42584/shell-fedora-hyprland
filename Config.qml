pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Réglages persistés du shell, dans ~/.config/shell-fedora-niri/config.json.
// Le fichier est créé au premier lancement ; on peut l'éditer à la main (rechargé à chaud).
Singleton {
    id: root

    readonly property string dossier: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/shell-fedora-niri"

    // "complete" ou "pastille" (tuile « Barre » du centre de contrôle)
    property alias barre: json.barre
    // "sombre", "mixte" ou "clair"
    property alias theme: json.theme
    // Accent quand matugen n'a pas produit de palette
    property alias accent: json.accent
    property alias nePasDeranger: json.nePasDeranger
    property alias eclairageNocturne: json.eclairageNocturne
    // Fond de l'écran de verrouillage ; vide = la lune du dépôt
    property alias fondEcran: json.fondEcran
    // Commandes externes (applis de paramètres, éclairage nocturne)
    property alias commandeParametres: json.commandeParametres
    property alias commandeParametresWifi: json.commandeParametresWifi
    property alias commandeParametresBluetooth: json.commandeParametresBluetooth
    property alias commandeParametresSon: json.commandeParametresSon
    property alias commandeParametresEnergie: json.commandeParametresEnergie
    property alias commandeEclairageNocturne: json.commandeEclairageNocturne
    property alias terminal: json.terminal

    FileView {
        path: root.dossier + "/config.json"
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
