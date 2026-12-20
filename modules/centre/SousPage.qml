import QtQuick
import QtQuick.Templates as T
import qs
import qs.composants

// Sous-menu du centre de contrôle, posé dans une carte sous la rangée de l'élément (comme GNOME).
// En-tête retour ‹ + titre (+ interrupteur), liste défilante (l'élément actif en tête), lien « Paramètres … ».
Item {
    id: root

    property string titre
    property bool aInterrupteur: false
    property bool active: false
    // [{ nom, icone, etat, protege, coche, choisir: function }]
    property var elements: []
    property string vide: ""
    property string parametres: ""
    property int marge: Theme.centre.marge

    signal retour
    signal basculer
    signal ouvrirParametres

    // Hauteur du contenu seul (en-tête, liste entière, pied) : le panneau s'y réduit si elle est plus petite que la vue principale
    readonly property real hauteurContenu: haut.y + haut.height + Theme.espace.s
        + (elements.length > 0 ? liste.contentHeight : 40) + Theme.espace.s + pied.height + root.marge

    Column {
        id: haut
        x: root.marge
        y: root.marge
        width: parent.width - 2 * root.marge
        spacing: Theme.espace.s

        Item {
            width: parent.width
            height: 40
            BoutonRond {
                anchors.verticalCenter: parent.verticalCenter
                icone: "gauche"
                Accessible.name: "Retour"
                onClicked: root.retour()
            }
            Texte {
                x: 48
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 48 - (inter.visible ? 56 : 0)
                text: root.titre
                font.pixelSize: Theme.centre.menuTitre
                font.weight: Theme.poidsFort
            }
            Interrupteur {
                id: inter
                visible: root.aInterrupteur
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.active
                onToggled: root.basculer()
                Accessible.name: root.titre
            }
        }
    }

    ListView {
        id: liste
        x: root.marge
        y: haut.y + haut.height + Theme.espace.s
        width: haut.width + 10
        height: pied.y - y - Theme.espace.s
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.elements
        T.ScrollBar.vertical: BarreDefilement {}
        delegate: LigneMenu {
            required property var modelData
            width: haut.width
            texte: modelData.nom
            icone: modelData.icone ?? ""
            etat: modelData.etat ?? ""
            protege: modelData.protege ?? false
            coche: modelData.coche ?? false
            onClicked: modelData.choisir()
        }

        Texte {
            anchors.centerIn: parent
            visible: root.elements.length === 0
            text: root.vide
            color: Theme.texteDiscret
        }
    }

    Column {
        id: pied
        x: root.marge
        y: parent.height - root.marge - height
        width: haut.width
        visible: root.parametres !== ""
        height: visible ? implicitHeight : 0
        spacing: Theme.espace.s
        Rectangle {
            x: 12
            width: parent.width - 24
            height: 1
            color: Theme.separateur
        }
        LigneMenu {
            width: parent.width
            texte: root.parametres
            onClicked: root.ouvrirParametres()
        }
    }
}
