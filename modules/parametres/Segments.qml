import QtQuick
import qs
import qs.composants

// Choix segmenté en pilule : [{ id, nom }], le choix coché sur fond accent
Rectangle {
    id: root
    property var choix: []
    property string valeur
    signal choisi(string id)

    implicitWidth: rangee.width + 6
    implicitHeight: 34
    radius: height / 2
    color: Theme.bouton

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
                fond: coche ? Theme.accent : "transparent"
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
