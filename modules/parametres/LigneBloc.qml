import QtQuick
import qs
import qs.composants

// Ligne d'un bloc : titre, sous-titre, et ce qu'on pose à droite ; `gauche` pour une icône ou une case
Item {
    id: root
    property string titre
    property string precision      // à côté du titre, en discret (versions)
    property string sousTitre
    property bool gras: false
    property bool premiere: false
    property alias gauche: gauche.data
    default property alias droite: droite.data

    width: parent.width
    implicitHeight: Math.max(56, textes.height + 20)

    Rectangle {
        visible: !root.premiere
        width: parent.width
        height: 1
        color: Theme.separateur
    }
    Row {
        id: gauche
        x: Theme.espace.l
        anchors.verticalCenter: parent.verticalCenter
    }
    Column {
        id: textes
        anchors.left: gauche.right
        anchors.leftMargin: gauche.width > 0 ? 14 : 0
        anchors.right: droite.left
        anchors.rightMargin: droite.width > 0 ? Theme.espace.l : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Row {
            width: parent.width
            spacing: 6
            Texte {
                id: titre
                width: Math.min(implicitWidth, parent.width)
                text: root.titre
                font.weight: root.gras ? Theme.poidsFort : Theme.poidsNormal
            }
            Texte {
                width: Math.min(implicitWidth, parent.width - titre.width - 6)
                text: root.precision
                color: Theme.texteSecondaire
            }
        }
        Texte {
            visible: root.sousTitre !== ""
            width: parent.width
            text: root.sousTitre
            wrapMode: Text.Wrap
            font.pixelSize: Theme.taille.secondaire
            color: Theme.texteSecondaire
        }
    }
    Row {
        id: droite
        anchors.right: parent.right
        anchors.rightMargin: Theme.espace.l
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
    }
}
