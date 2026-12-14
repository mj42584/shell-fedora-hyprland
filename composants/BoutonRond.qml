import QtQuick
import qs

// Bouton rond 36 px de la ligne système (Capture, Paramètres, Verrouiller, Éteindre)
Bouton {
    id: root
    property string icone
    property real tailleIcone: 16
    implicitWidth: Theme.centre.boutonRond
    implicitHeight: Theme.centre.boutonRond
    fond: Theme.bouton
    fondSurvol: Theme.survol
    contentItem: Item {
        Icone {
            anchors.centerIn: parent
            nom: root.icone
            taille: root.tailleIcone
            couleur: Theme.texte
        }
    }
}
