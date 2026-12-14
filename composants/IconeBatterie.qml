import QtQuick
import qs

// Batterie de la maquette : contour arrondi, remplissage selon la charge, borne à droite.
Item {
    id: root

    property real niveau: 1          // 0 à 1
    property bool enCharge: false
    property color couleur: Theme.texte

    implicitWidth: 18
    implicitHeight: 12

    Rectangle {
        id: corps
        width: parent.width - 3
        height: parent.height
        radius: 3
        color: "transparent"
        border.width: 1.5
        border.color: root.couleur

        Rectangle {
            x: 3
            y: 3
            height: parent.height - 6
            width: Math.max(1, (parent.width - 6) * Math.max(0, Math.min(1, root.niveau)))
            radius: 1
            color: root.couleur
        }
    }

    Rectangle {
        anchors.left: corps.right
        anchors.leftMargin: 1
        anchors.verticalCenter: parent.verticalCenter
        width: 1.5
        height: 4
        radius: 1
        color: root.couleur
    }

    // Éclair de charge, posé sur le corps
    Icone {
        visible: root.enCharge
        anchors.centerIn: corps
        nom: "eclair"
        taille: 10
        trait: 3
        couleur: root.couleur
    }
}
