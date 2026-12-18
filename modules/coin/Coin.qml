import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Coin actif en haut à gauche (comme niri et GNOME) : y pousser la souris ouvre ou ferme la vue d'ensemble.
// Seulement sous Hyprland : niri a déjà le sien.
PanelWindow {
    required property var modelData
    screen: modelData
    visible: Compositeur.hyprland

    anchors {
        top: true
        left: true
    }
    implicitWidth: 1
    implicitHeight: 1
    exclusiveZone: 0
    // Dans le vrai coin, par-dessus la zone réservée par la barre
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-niri-coin"

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: Hypr.vueEnsemble()
    }
}
