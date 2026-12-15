import QtQuick
import QtQuick.Templates as T
import qs

// Interrupteur (Ne pas déranger du panneau des non lues)
T.Switch {
    id: root
    focusPolicy: Qt.TabFocus
    implicitWidth: 44
    implicitHeight: 24
    indicator: Rectangle {
        width: 44
        height: 24
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.piste
        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
        Rectangle {
            x: root.checked ? parent.width - width - 3 : 3
            y: 3
            width: 18
            height: 18
            radius: height / 2
            color: "#FFFFFF"
            Behavior on x {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }
        AnneauFocus {
            cible: root
        }
    }
}
