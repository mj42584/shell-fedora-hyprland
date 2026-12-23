import QtQuick
import qs
import qs.composants

// Grille de thèmes à choisir, chacun avec son aperçu : [{ id, nom, apercu: [fichiers] }]
Grid {
    id: root
    property var choix: []
    property string valeur
    property real taille: 32
    signal choisi(string id)

    columns: Math.max(2, Math.floor((width + spacing) / 220))
    width: parent.width
    spacing: Theme.espace.m

    Repeater {
        model: root.choix
        Bouton {
            id: tuile
            required property var modelData
            readonly property bool choisie: modelData.id === root.valeur
            width: (root.width - (root.columns - 1) * root.spacing) / root.columns
            height: root.taille + 58
            arrondi: Theme.arrondi.fenetre
            fond: Theme.inactif
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.nom
            Accessible.checked: choisie
            onClicked: root.choisi(modelData.id)
            contentItem: Item {
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Theme.espace.l
                    spacing: Theme.espace.s
                    Repeater {
                        model: tuile.modelData.apercu
                        Image {
                            required property string modelData
                            width: root.taille
                            height: root.taille
                            source: "file://" + modelData
                            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                    }
                }
                Texte {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.espace.m
                    x: Theme.espace.m
                    width: parent.width - 2 * x
                    horizontalAlignment: Text.AlignHCenter
                    text: tuile.modelData.nom
                    font.weight: tuile.choisie ? Theme.poidsFort : Theme.poidsNormal
                }
                Rectangle {
                    anchors.fill: parent
                    visible: tuile.choisie
                    radius: Theme.arrondi.fenetre
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.accent
                }
            }
        }
    }
}
