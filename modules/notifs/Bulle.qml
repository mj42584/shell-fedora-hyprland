import QtQuick
import QtQuick.Effects
import Quickshell.Services.Notifications
import qs
import qs.services
import qs.composants

// Une bulle : entre par la droite, reste quelques secondes (sauf urgente, et pas tant que la souris est dessus), puis part.
Item {
    id: root

    property Notification notif
    readonly property bool urgente: Notifs.critique(notif)
    property bool partie: false

    width: 360
    height: carte.height
    opacity: 0

    Component.onCompleted: entree.start()

    ParallelAnimation {
        id: entree
        NumberAnimation {
            target: carte
            property: "x"
            from: 40
            to: 0
            duration: Theme.dureeOuvrir
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "opacity"
            from: 0
            to: 1
            duration: Theme.dureeOuvrir
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: sortie
        ParallelAnimation {
            NumberAnimation {
                target: carte
                property: "x"
                to: 40
                duration: Theme.dureeFermer
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: Theme.dureeFermer
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: Notifs.retirerBulle(root.notif.id)
        }
    }

    Timer {
        running: !root.urgente && !survol.hovered && !sortie.running
        interval: Config.dureeBulles * 1000
        onTriggered: sortie.start()
    }

    HoverHandler {
        id: survol
    }

    RectangularShadow {
        anchors.fill: carte
        radius: carte.radius
        offset.y: 8
        blur: 24
        color: Theme.alpha(Theme.ombre, 0.8)
    }

    CarteNotifServeur {
        id: carte
        width: 360
        bulle: true
        notif: root.notif
        onActiver: sortie.start()
        onRanger: sortie.start()
    }
}
