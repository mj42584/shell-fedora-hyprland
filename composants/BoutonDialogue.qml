import QtQuick
import qs

// Bouton de dialogue (arrondi 10) : neutre ou accent
Bouton {
    id: root
    property string texte
    property bool principal: false
    implicitHeight: 40
    arrondi: Theme.interieur(Theme.arrondi.panneau, Theme.espace.xl)
    fond: principal ? Theme.accent : Theme.bouton
    fondSurvol: principal ? Qt.rgba(1, 1, 1, 0.1) : Theme.survol
    contentItem: Texte {
        text: root.texte
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theme.taille.libelle
        font.weight: Theme.poidsFort
        color: root.principal ? Theme.surAccent : Theme.texte
    }
}
