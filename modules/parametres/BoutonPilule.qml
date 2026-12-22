import QtQuick
import qs
import qs.composants

// Bouton en pilule : neutre ou accent
Bouton {
    id: root
    property string texte
    property bool principal: false
    implicitHeight: 34
    leftPadding: Theme.espace.l
    rightPadding: Theme.espace.l
    opacity: enabled ? 1 : 0.5
    fond: principal ? Theme.accent : Theme.bouton
    fondSurvol: principal ? Qt.rgba(1, 1, 1, 0.1) : Theme.survol
    Accessible.name: texte
    contentItem: Texte {
        text: root.texte
        horizontalAlignment: Text.AlignHCenter
        font.weight: Theme.poidsFort
        color: root.principal ? Theme.surAccent : Theme.texte
    }
}
