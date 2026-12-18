import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Espaces de travail (Niri ou Hyprland) de cet écran, en points ; l'actif s'étire en pilule 22×8.
// Le modèle ne contient que les identifiants : les points restent en place quand l'espace actif change,
// si bien que l'ancienne pilule rétrécit pendant que la nouvelle s'étire, au moment où le compositeur change d'espace.
Rectangle {
    id: root
    property string sortie

    implicitWidth: rangee.implicitWidth + 20
    implicitHeight: 22
    radius: height / 2
    color: survol.hovered ? Theme.zoneSurvol : "transparent"
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }
    HoverHandler {
        id: survol
    }

    Row {
        id: rangee
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: ScriptModel {
                values: Compositeur.espacesDe(root.sortie).map(e => e.id)
            }

            Rectangle {
                id: point
                required property int modelData
                readonly property bool actif: Compositeur.espaces.find(e => e.id === modelData)?.is_active ?? false
                anchors.verticalCenter: parent.verticalCenter
                width: actif ? 22 : 8
                height: 8
                radius: height / 2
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
                    onClicked: Compositeur.allerA(point.modelData)
                }
            }
        }
    }
}
