import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Vignette d'un fond d'écran dans le lanceur : image recadrée, voile au survol,
// pastille accent cochée sur le fond actuel, anneau clavier.
Item {
    id: root

    property string image
    property real arrondi: 8
    property bool anneau: false
    readonly property bool actuel: image === Fonds.actuel
    readonly property alias survolee: souris.containsMouse
    signal clique
    signal bouge

    ClippingRectangle {
        id: vignette
        anchors.fill: parent
        radius: root.arrondi
        color: Theme.inactif
        scale: souris.pressed ? 0.97 : 1
        Behavior on scale {
            NumberAnimation {
                duration: 120
            }
        }

        Image {
            anchors.fill: parent
            source: Theme.source(root.image)
            sourceSize.width: 2 * vignette.width
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                Anim {}
            }
        }
        // Survol : léger voile clair
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(1, 1, 1, 0.12)
            visible: souris.containsMouse
        }
    }

    // Fond actuel : pastille accent avec une coche, dans le coin
    Rectangle {
        visible: root.actuel
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.espace.s
        width: 20
        height: 20
        radius: width / 2
        color: Theme.accent
        Icone {
            anchors.centerIn: parent
            nom: "coche"
            taille: 12
            couleur: Theme.surAccent
        }
    }

    // Contour clavier : 2 px accent, décalé de 2 px
    Rectangle {
        visible: root.anneau
        anchors.fill: parent
        anchors.margins: -4
        radius: root.arrondi + 4
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }

    MouseArea {
        id: souris
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: root.bouge()
        onClicked: root.clique()
    }
}
