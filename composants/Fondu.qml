import QtQuick

// Fondu standard (« Fondu on opacity {} ») : 250 ms pour apparaître, 150 ms pour disparaître.
// Le sens vient de targetValue, à jour avant le départ de l'animation : lu dans une autre propriété, il peut
// encore avoir son ancienne valeur, et une fermeture partait alors avec la durée et le retard de l'ouverture.
Behavior {
    id: fondu
    property bool ouverture: targetValue > 0
    // Attente avant d'apparaître (pas pour disparaître)
    property int retard: 0
    SequentialAnimation {
        PauseAnimation {
            duration: fondu.ouverture ? fondu.retard : 0
        }
        Anim {
            ouverture: fondu.ouverture
        }
    }
}
