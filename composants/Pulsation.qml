import QtQuick
import qs

// « En cours » (« Pulsation on opacity { running: … } ») : lancement d'une appli, enregistrement
SequentialAnimation {
    loops: Animation.Infinite
    NumberAnimation {
        to: 0.35
        duration: Theme.dureeLente
        easing.type: Easing.InOutSine
    }
    NumberAnimation {
        to: 1
        duration: Theme.dureeLente
        easing.type: Easing.InOutSine
    }
}
