import QtQuick
import QtQuick.Templates as T
import qs

// Barre de défilement fine
T.ScrollBar {
    id: root
    implicitWidth: 6
    policy: T.ScrollBar.AsNeeded
    contentItem: Rectangle {
        implicitWidth: 6
        radius: width / 2
        color: root.pressed ? Theme.texteSecondaire : Theme.texteDiscret
        opacity: root.size < 1 ? (root.active ? 0.9 : 0.5) : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.dureeEtat
            }
        }
    }
}
