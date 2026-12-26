import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs

// Icône symbolique du shell : celle du thème Papirus (Papirus-Dark en sombre et mixte, Papirus en clair),
// recolorée dans la couleur voulue (texte par défaut). `nom` est un nom court du shell ou un nom d'icône du thème.
Item {
    id: root

    property string nom
    property color couleur: Theme.texte
    property real taille: 16

    implicitWidth: taille
    implicitHeight: taille

    readonly property var noms: ({
        "wifi": "network-wireless-signal-excellent",
        "bluetooth": "bluetooth-active",
        "energie": "power-profile-balanced",
        "nuit": "night-light",
        "sombre": "display-brightness",
        "deranger": "notifications-disabled",
        "notifications": "notifications",
        "avion": "airplane-mode",
        "antiveille": "caffeine-cup-full",
        "capture": "applets-screenshooter",
        "parametres": "emblem-system",
        "verrou": "system-lock-screen",
        "cadenas": "changes-prevent",
        "cadenas-ouvert": "changes-allow",
        "oeil": "view-reveal",
        "oeil-barre": "view-conceal",
        "majuscules": "keyboard-caps-lock-filled",
        "eteindre": "system-shutdown",
        "veille": "system-suspend",
        "redemarrer": "system-reboot",
        "deconnecter": "system-log-out",
        "casque": "audio-headphones",
        "haut-parleurs": "audio-speakers",
        "micro": "audio-input-microphone",
        "camera": "camera-web",
        "ecran": "screen-shared",
        "soleil": "display-brightness-high",
        "droite": "pan-end",
        "gauche": "go-previous",
        "bas": "pan-down",
        "coche": "object-select",
        "copier": "edit-copy",
        "fermer": "window-close",
        "chercher": "system-search",
        "utilisateur": "avatar-default",
        "fleche": "go-next",
        "clavier": "input-keyboard",
        "souris": "input-mouse",
        "bulle": "notifications",
        "filaire": "network-wired",
        "protege": "network-wireless-encrypted",
        "info": "help-about",
        "alerte": "dialog-warning"
    })
    readonly property string theme: (noms[nom] ?? nom).replace(/-symbolic$/, "") + "-symbolic"

    IconImage {
        id: image
        anchors.fill: parent
        source: root.nom ? Quickshell.iconPath(root.theme, true) : ""
        visible: false
    }
    // Luminosité au maximum puis colorisation : l'icône prend exactement `couleur`, transparence comprise.
    MultiEffect {
        anchors.fill: parent
        source: image
        brightness: 1
        colorization: 1
        colorizationColor: root.couleur
    }
}
