import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Bulles en haut à droite de l'écran actif (focus Niri).
// Normale : 5 s puis rangée (point accent). Urgente et batterie critique : restent.
PanelWindow {
    id: fenetre

    screen: Etat.ecranActif
    visible: !Etat.verrouille && (Notifs.bulles.length > 0 || Energie.critique)

    anchors {
        top: true
        right: true
    }
    // 16 px sous la barre complète ; en pastille et en plein écran (pas de barre), 16 px sous le bord de l'écran.
    // À 12 px du bord droit.
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    readonly property int haut: (Etat.pastille || Etat.pleinEcran ? 0 : Theme.hauteurBarre) + Theme.espace.l
    implicitWidth: 360 + Theme.espace.m + marge
    implicitHeight: Math.max(1, colonne.height + haut + marge)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-niri-bulles"

    // Place pour l'ombre des bulles
    readonly property int marge: 32

    Column {
        id: colonne
        x: fenetre.marge
        y: fenetre.haut
        width: 360
        spacing: Theme.espace.s

        CarteBatterie {
            id: batterie
            width: 360
            bulle: true
            visible: Energie.critique
        }

        Repeater {
            model: Notifs.bulles.map(id => Notifs.liste.find(n => n.id === id)).filter(n => n)

            Bulle {
                required property var modelData
                notif: modelData
            }
        }
    }
}
