import QtQuick
import qs

// Animation standard : 250 ms à l'ouverture, 150 ms à la fermeture.
NumberAnimation {
    property bool ouverture: true
    duration: ouverture ? Theme.dureeOuvrir : Theme.dureeFermer
    easing.type: ouverture ? Easing.OutCubic : Easing.InCubic
}
