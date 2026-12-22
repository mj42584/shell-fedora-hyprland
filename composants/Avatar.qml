import QtQuick
import Quickshell.Widgets
import qs
import qs.services

// Avatar rond : ~/.face, sinon l'icône utilisateur
Item {
    property real taille: 72
    implicitWidth: taille
    implicitHeight: taille

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.shellClair ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.12)
        visible: photo.status !== Image.Ready
        Icone {
            anchors.centerIn: parent
            nom: "utilisateur"
            taille: parent.width * 0.42
        }
    }
    ClippingRectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        visible: photo.status === Image.Ready
        Image {
            id: photo
            anchors.fill: parent
            source: Utilisateur.avatar
            cache: false
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(parent.width * 2, parent.height * 2)
        }
    }
}
