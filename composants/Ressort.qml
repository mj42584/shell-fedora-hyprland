import QtQuick

// Ressort de la pastille (raideur 170, amortissement 20 : ~2 % de dépassement, ~700 ms).
// shortcut: approché par une courbe OutBack (dépassement 0,75 ≈ 2 %) ; passer à un vrai ressort si l'effet déçoit.
NumberAnimation {
    duration: 700
    easing.type: Easing.OutBack
    easing.overshoot: 0.75
}
