import QtQuick
import qs

// Bouton rond, 36 px par défaut
Bouton {
    id: root
    property string icone
    property real tailleIcone: 16
    property color couleur: Theme.texte
    implicitWidth: Theme.centre.boutonRond
    implicitHeight: Theme.centre.boutonRond
    fond: Theme.bouton
    fondSurvol: Theme.survol
    contentItem: Item {
        Icone {
            anchors.centerIn: parent
            nom: root.icone
            taille: root.tailleIcone
            couleur: root.couleur
        }
    }
}
