import QtQuick
import qs

// Contour clavier : anneau de 2 px couleur accent, décalé de 2 px, uniquement en navigation clavier.
// À placer dans l'élément entouré (anchors.fill: parent).
Rectangle {
    property Item cible
    property real arrondi: parent.height / 2
    visible: cible?.visualFocus ?? false
    anchors.fill: parent
    anchors.margins: -4
    radius: arrondi + 4
    color: "transparent"
    border.width: 2
    border.color: Theme.accent
    z: 100
}
