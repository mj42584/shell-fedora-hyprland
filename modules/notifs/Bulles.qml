import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Bulles de l'écran actif (focus du compositeur), en haut à droite ou sous la pastille (paramètres).
// Normale : quelques secondes puis rangée (point accent). Urgente et batterie critique : restent, sauf rangées par leur croix.
PanelWindow {
    id: fenetre

    screen: Etat.ecranActif
    // Pas de bulle quand la liste ouverte montre déjà les notifications
    visible: !Etat.verrouille && Etat.panneau !== "notifs" && (Notifs.bulles.length > 0 || batterie.visible)

    anchors {
        top: true
        right: !centrees
    }
    readonly property bool centrees: Config.positionBulles === "pastille"
    // Alignées sous la pastille ; en plein écran, 16 px sous le bord. À 12 px du bord droit.
    exclusionMode: ExclusionMode.Ignore
    readonly property int haut: Etat.pleinEcran ? Theme.espace.l : 2 * Theme.ecartHaut + Theme.hauteurPastille + Theme.espace.s
    implicitWidth: marge + 360 + (centrees ? marge : Theme.espace.m)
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
            visible: Energie.critique && !Notifs.batterieRangee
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
