import QtQuick
import Quickshell.Widgets
import qs

// Image recadrée aux coins arrondis, décodée à sa taille affichée
ClippingRectangle {
    id: root
    property string chemin
    radius: Theme.arrondi.fenetre
    color: Theme.inactif
    Image {
        anchors.fill: parent
        source: Theme.source(root.chemin)
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
    }
}
