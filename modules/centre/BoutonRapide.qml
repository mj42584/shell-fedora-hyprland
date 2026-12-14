import QtQuick
import QtQuick.Templates as T
import qs
import qs.composants

// Bouton pilule 48 px des réglages rapides (comme GNOME) :
// icône 16, titre en gras, sous-titre ; coché = fond accent ; partie flèche optionnelle qui ouvre un menu.
Item {
    id: root

    property string icone
    property string titre
    property string sousTitre
    property bool coche: false
    property bool aMenu: false
    property bool menuOuvert: false

    signal clicked
    signal ouvrirMenu

    readonly property color avantPlan: coche ? Theme.surAccent : Theme.texte

    implicitHeight: Theme.centre.bouton

    T.AbstractButton {
        id: principal
        anchors.left: parent.left
        anchors.right: root.aMenu ? fleche.left : parent.right
        anchors.rightMargin: root.aMenu ? 1 : 0
        height: parent.height
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        onClicked: root.clicked()
        Keys.onReturnPressed: clicked()
        Accessible.name: root.titre
        Accessible.checkable: true
        Accessible.checked: root.coche

        background: Rectangle {
            topLeftRadius: height / 2
            bottomLeftRadius: height / 2
            topRightRadius: root.aMenu ? 0 : height / 2
            bottomRightRadius: root.aMenu ? 0 : height / 2
            color: {
                const c = root.coche ? Theme.accent : Theme.bouton;
                return principal.hovered ? Qt.tint(c, Theme.survol) : c;
            }
            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
            AnneauFocus {
                cible: principal
                arrondi: height / 2
            }
        }

        contentItem: Row {
            leftPadding: 15
            rightPadding: 9
            spacing: 9
            Icone {
                anchors.verticalCenter: parent.verticalCenter
                nom: root.icone
                couleur: root.avantPlan
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: principal.width - 15 - 9 - 16 - 9
                Texte {
                    width: parent.width
                    text: root.titre
                    font.weight: Theme.poidsFort
                    color: root.avantPlan
                }
                Texte {
                    width: parent.width
                    visible: text !== ""
                    text: root.sousTitre
                    font.pixelSize: Theme.taille.secondaire
                    color: root.avantPlan
                }
            }
        }
    }

    // Séparateur 1 px entre le bouton et sa flèche
    Rectangle {
        visible: root.aMenu
        anchors.right: fleche.left
        width: 1
        height: parent.height
        color: root.coche ? Qt.rgba(1, 1, 1, 0.3) : Theme.separateurInactif
    }

    T.AbstractButton {
        id: fleche
        visible: root.aMenu
        anchors.right: parent.right
        width: 40
        height: parent.height
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        onClicked: root.ouvrirMenu()
        Keys.onReturnPressed: clicked()
        Accessible.name: "Menu " + root.titre

        background: Rectangle {
            topRightRadius: height / 2
            bottomRightRadius: height / 2
            color: {
                const c = root.coche ? Theme.accentClair : Theme.fleche;
                return fleche.hovered ? Qt.tint(c, Theme.survol) : c;
            }
            AnneauFocus {
                cible: fleche
                arrondi: height / 2
            }
        }
        contentItem: Item {
            Icone {
                anchors.centerIn: parent
                nom: root.menuOuvert ? "bas" : "droite"
                taille: 14
                trait: 2.4
                couleur: root.avantPlan
            }
        }
    }
}
