import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.composants

// Case de la grille du lanceur : icône et nom ; choisie = fond et anneau à l'accent
MouseArea {
    id: root

    property var entree
    property bool actif: false
    property int tailleIcone: 48
    signal survole(real sx, real sy)

    height: tailleIcone + 46
    hoverEnabled: true
    onPositionChanged: souris => survole(souris.x, souris.y)
    Accessible.role: Accessible.Button
    Accessible.name: entree?.name ?? ""

    Rectangle {
        anchors.fill: parent
        visible: root.actif
        radius: Theme.interieur(Theme.arrondi.bloc, border.width)
        color: Theme.bouton
        border.width: 2
        border.color: Theme.accent
    }
    IconImage {
        y: 12
        anchors.horizontalCenter: parent.horizontalCenter
        implicitSize: root.tailleIcone
        source: root.entree?.icon.startsWith("/") ? root.entree.icon : Quickshell.iconPath(root.entree?.icon || "application-x-executable", "application-x-executable")
        asynchronous: true
    }
    Texte {
        x: 4
        y: root.tailleIcone + 20
        width: parent.width - 8
        height: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.entree?.name ?? ""
        font.pixelSize: Theme.taille.secondaire
    }
}
