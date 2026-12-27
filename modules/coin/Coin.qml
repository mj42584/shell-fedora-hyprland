import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Coin actif en haut à gauche (comme GNOME) : y pousser la souris ouvre ou ferme la vue d'ensemble de Hyprland.
// Vue ouverte, le plugin ne laisse passer la souris que sur une surface du dessus : sur 1 px, on ne saurait pas qu'elle a quitté
// le coin, et y revenir ne refermerait pas la vue. La surface s'agrandit donc après l'ouverture, jusqu'à ce que la souris en sorte.
PanelWindow {
    id: coin
    property bool sortie: true    // la souris a quitté le coin depuis la dernière bascule
    property bool grande: false

    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
    }
    implicitWidth: grande ? 48 : 1
    implicitHeight: implicitWidth
    // Dans le vrai coin, par-dessus la zone réservée par la pastille (sans exclusiveZone, qui repasserait en Manual)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-hyprland-coin"

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: souris(mouseX, mouseY)
        onPositionChanged: e => souris(e.x, e.y)
        onExited: {
            coin.sortie = true;
            coin.grande = false;
        }
        function souris(x, y) {
            if (x >= 1 || y >= 1) {
                coin.sortie = true;
            } else if (coin.sortie) {
                coin.sortie = false;
                coin.grande = true;
                Hypr.vueEnsemble();
            }
        }
    }
}
