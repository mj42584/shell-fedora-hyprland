import QtQuick
import qs
import qs.composants

// Ligne de menu de 36 px : nom, indice discret, coche si sélectionnée
Bouton {
    id: root
    property string texte
    property string indice
    property bool coche: false

    implicitHeight: Theme.centre.menuLigne
    arrondi: 12
    leftPadding: 12
    rightPadding: 12
    contentItem: Row {
        spacing: 12
        Texte {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - indiceTexte.width - coche.width - 24
            text: root.texte
        }
        Texte {
            id: indiceTexte
            anchors.verticalCenter: parent.verticalCenter
            text: root.indice
            font.pixelSize: Theme.taille.secondaire
            color: Theme.texteDiscret
        }
        Icone {
            id: coche
            anchors.verticalCenter: parent.verticalCenter
            nom: "coche"
            trait: 2.4
            opacity: root.coche ? 1 : 0
        }
    }
}
