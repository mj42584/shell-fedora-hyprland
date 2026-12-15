import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// Fenêtre plein écran assombrie à 50 % pour un dialogue modal (comme GNOME).
// Le dialogue n'apparaît que sur l'écran actif ; les autres sont seulement assombris.
PanelWindow {
    id: root

    property bool ouvert: false
    property bool principal: false
    default property alias contenu: zone.data
    signal annuler

    visible: ouvert || voile.opacity > 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-niri-dialogue"
    WlrLayershell.keyboardFocus: ouvert && principal ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
        id: voile
        anchors.fill: parent
        color: "#000000"
        opacity: root.ouvert ? 0.5 : 0
        Behavior on opacity {
            Anim {
                ouverture: root.ouvert
            }
        }
        MouseArea {
            anchors.fill: parent
        }
    }

    FocusScope {
        id: zone
        anchors.fill: parent
        focus: true
        visible: root.principal
        Keys.onEscapePressed: root.annuler()
    }
}
