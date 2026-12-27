import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// Dock toujours visible : cette surface vide, au bord bas, lui réserve sa place (celle du dock couvre tout l'écran).
// 8 px sous le dock et 8 au-dessus, avec les gaps de Hyprland comme pour la pastille.
PanelWindow {
    required property var modelData
    screen: modelData
    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: 1
    exclusiveZone: Math.max(0, 2 * Theme.ecartHaut + Config.dockTaille + 28 + Config.anneau - Config.gaps)
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "shell-fedora-hyprland-place-dock"
}
