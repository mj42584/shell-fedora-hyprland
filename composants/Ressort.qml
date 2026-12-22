import QtQuick
import qs

// Ressort de la pastille (raideur 170, amortissement 20 : ~2 % de dépassement, ~700 ms).
// Sans rebond : le rythme des fenêtres (250 ms), pour partir et revenir par un bord de l'écran.
// shortcut: approché par une courbe OutBack (dépassement 0,75 ≈ 2 %) ; passer à un vrai ressort si l'effet déçoit.
NumberAnimation {
    property bool rebond: true
    duration: rebond ? Theme.dureeRessort : Theme.dureeOuvrir
    easing.type: rebond ? Easing.OutBack : Easing.OutCubic
    easing.overshoot: 0.75
}
