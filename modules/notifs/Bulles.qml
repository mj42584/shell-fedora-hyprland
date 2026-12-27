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
    // Pastille ouverte : à droite quand même, sinon elles la recouvriraient
    readonly property bool centrees: Config.positionBulles === "pastille" && Etat.panneau === ""
    // Alignées sous la pastille ; en plein écran, 16 px sous le bord. À 12 px du bord droit.
    exclusionMode: ExclusionMode.Ignore
    readonly property int haut: Etat.pleinEcran ? Theme.espace.l : 2 * Theme.ecartHaut + Theme.hauteurPastille + Theme.espace.s
    implicitWidth: marge + 360 + (centrees ? marge : Theme.espace.m)
    // Hauteur fixe : si la surface grandissait avec les bulles, Hyprland étirait son image un instant et les bulles s'écrasaient.
    // Seules les bulles prennent la souris.
    implicitHeight: screen?.height ?? 1
    mask: Region {
        item: colonne
    }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-hyprland-bulles"

    // Place pour l'ombre des bulles
    readonly property int marge: 32

    Column {
        id: colonne
        x: fenetre.marge
        y: fenetre.haut
        width: 360
        spacing: Theme.espace.s
        // Une bulle arrive ou part : les autres glissent à leur place
        move: Transition {
            Anim {
                property: "y"
            }
        }

        CarteBatterie {
            id: batterie
            width: 360
            bulle: true
            opacity: Energie.critique && !Notifs.batterieRangee ? 1 : 0
            visible: opacity > 0
            Fondu on opacity {}
        }

        Repeater {
            // ScriptModel : une nouvelle bulle s'ajoute aux autres ; avec un simple tableau, toutes étaient recréées
            // (entrée rejouée et durée remise à zéro)
            model: ScriptModel {
                values: Notifs.bulles.map(id => Notifs.liste.find(n => n.id === id)).filter(n => n)
            }

            Bulle {
                required property var modelData
                notif: modelData
            }
        }
    }
}
