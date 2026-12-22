import QtQuick
import qs
import qs.composants

// Choix segmenté en pilule : [{ id, nom }], le choix coché sur fond accent
Rectangle {
    id: root
    property var choix: []
    property var valeur
    signal choisi(var id)

    implicitWidth: rangee.width + 6
    implicitHeight: 34
    radius: height / 2
    color: Theme.bouton

    // Le fond accent glisse d'un choix à l'autre ; posé d'emblée à l'affichage
    property Item boutonCoche: null
    Rectangle {
        visible: root.boutonCoche !== null
        x: rangee.x + (root.boutonCoche?.x ?? 0)
        y: rangee.y
        width: root.boutonCoche?.width ?? 0
        height: 28
        radius: height / 2
        color: Theme.accent
        Behavior on x {
            enabled: glisse.running
            Anim {}
        }
        Behavior on width {
            enabled: glisse.running
            Anim {}
        }
    }
    Timer {
        id: glisse
        interval: Theme.dureeOuvrir
    }

    Row {
        id: rangee
        x: 3
        y: 3
        Repeater {
            model: root.choix
            Bouton {
                required property var modelData
                readonly property bool coche: modelData.id === root.valeur
                height: 28
                leftPadding: 14
                rightPadding: 14
                onCocheChanged: if (coche) {
                    glisse.restart();
                    root.boutonCoche = this;
                }
                Component.onCompleted: if (coche) root.boutonCoche = this
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.nom
                Accessible.checked: coche
                onClicked: root.choisi(modelData.id)
                contentItem: Texte {
                    text: modelData.nom
                    font.pixelSize: Theme.taille.secondaire
                    font.weight: Theme.poidsFort
                    color: coche ? Theme.surAccent : Theme.texte
                }
            }
        }
    }
}
