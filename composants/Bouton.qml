import QtQuick
import QtQuick.Templates as T
import qs

// Bouton de base : fond qui s'éclaircit au survol, anneau clavier.
T.AbstractButton {
    id: root

    property color fond: "transparent"
    property color fondSurvol: Theme.survol
    property real arrondi: height / 2

    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    background: Rectangle {
        radius: root.arrondi
        color: root.hovered || root.down ? Qt.tint(root.fond, root.fondSurvol) : root.fond
        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
        AnneauFocus {
            cible: root
            arrondi: root.arrondi
        }
    }
}
