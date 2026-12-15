import QtQuick
import qs
import qs.services

// Point accent : des notifications sont arrivées depuis la dernière ouverture du panneau
Rectangle {
    width: 6
    height: 6
    radius: height / 2
    color: Theme.accent
    scale: Notifs.point ? 1 : 0
    visible: scale > 0
    Behavior on scale {
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutBack
        }
    }
}
