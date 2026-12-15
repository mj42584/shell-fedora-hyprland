import QtQuick
import qs

// Batterie : icône Papirus du niveau (par dizaine), variante en charge.
Icone {
    id: root

    property real niveau: 1          // 0 à 1
    property bool enCharge: false

    readonly property int dizaine: Math.max(0, Math.min(100, Math.round(niveau * 10) * 10))
    nom: "battery-level-" + dizaine + (enCharge ? (dizaine === 100 ? "-charged" : "-charging") : "")
    taille: 16
}
