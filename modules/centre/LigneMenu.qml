import QtQuick
import qs
import qs.composants

// Ligne de sous-page (40 px) : icône, nom (gras si actif) + état, cadenas, coche accent
Bouton {
    id: root
    property string texte
    property string icone
    property string etat
    property bool protege: false
    property bool coche: false

    implicitHeight: 40
    arrondi: Theme.interieur(Theme.arrondi.panneau, Theme.centre.marge)
    fond: coche ? Theme.carte : "transparent"
    leftPadding: 12
    rightPadding: 12
    Accessible.checkable: true
    Accessible.checked: coche
    contentItem: Row {
        spacing: 12
        Icone {
            id: ic
            visible: root.icone !== ""
            anchors.verticalCenter: parent.verticalCenter
            nom: root.icone
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (ic.visible ? 28 : 0) - (cadenas.visible ? 28 : 0) - (cocheIcone.visible ? 28 : 0)
            Texte {
                width: parent.width
                text: root.texte
                elide: Text.ElideRight
                font.weight: root.coche ? Theme.poidsFort : Font.Normal
            }
            Texte {
                visible: root.etat !== ""
                text: root.etat
                font.pixelSize: Theme.taille.secondaire
                color: Theme.texteSecondaire
            }
        }
        Icone {
            id: cadenas
            visible: root.protege
            anchors.verticalCenter: parent.verticalCenter
            nom: "protege"
            couleur: Theme.texteSecondaire
        }
        Icone {
            id: cocheIcone
            visible: root.coche
            anchors.verticalCenter: parent.verticalCenter
            nom: "coche"
            couleur: Theme.accent
        }
    }
}
