import QtQuick
import qs
import qs.services
import qs.composants

// Espaces de travail Niri de cet écran, en points ; l'actif s'étire en pilule 22×8.
Row {
    id: root
    property string sortie
    spacing: 6

    Repeater {
        model: Niri.espacesDe(root.sortie)

        Rectangle {
            id: point
            required property var modelData
            readonly property bool actif: modelData.is_active
            anchors.verticalCenter: parent.verticalCenter
            width: actif ? 22 : 8
            height: 8
            radius: 4
            color: actif ? Theme.texte : zone.containsMouse ? Theme.texteSecondaire : Theme.alpha(Theme.texte, 0.35)

            Behavior on width {
                Anim {}
            }
            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }

            MouseArea {
                id: zone
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.allerA(point.modelData.id)
            }
        }
    }
}
