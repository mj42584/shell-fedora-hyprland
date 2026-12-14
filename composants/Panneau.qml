import QtQuick
import QtQuick.Effects
import qs

// Panneau opaque (centre de contrôle, calendrier, lanceur, dialogues) :
// fond panneau + bordure, ombre, ouverture en fondu + échelle depuis 0,96 (part de l'élément cliqué).
Item {
    id: root

    default property alias contenu: boite.data
    property bool ouvert: false
    property int origine: Item.Center
    property real arrondi: Theme.arrondi.panneau
    property alias boite: boite

    implicitWidth: boite.implicitWidth
    implicitHeight: boite.implicitHeight
    width: implicitWidth
    height: implicitHeight

    visible: opacity > 0
    opacity: ouvert ? 1 : 0
    scale: ouvert ? 1 : Theme.echelleDepart
    transformOrigin: origine

    Behavior on opacity {
        Anim {
            ouverture: root.ouvert
        }
    }
    Behavior on scale {
        Anim {
            ouverture: root.ouvert
        }
    }

    RectangularShadow {
        anchors.fill: boite
        radius: root.arrondi
        offset.y: Theme.ombreY
        blur: Theme.ombreFlou
        color: Theme.ombre
    }

    // Les clics dans le panneau ne le ferment pas
    MouseArea {
        anchors.fill: boite
    }

    Rectangle {
        id: boite
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        width: implicitWidth
        height: implicitHeight
        radius: root.arrondi
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        clip: true
    }
}
