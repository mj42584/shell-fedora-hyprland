import QtQuick
import QtQuick.Templates as T
import qs
import qs.composants

// Sous-page façon Windows 11 : elle remplace tout le contenu des réglages rapides.
// En-tête retour ‹ + titre (+ interrupteur), liste défilante (l'élément actif en tête), lien « Paramètres … ».
Item {
    id: root

    property string titre
    property bool aInterrupteur: false
    property bool active: false
    // [{ nom, icone, etat, protege, coche, choisir: function, actions: [{ nom, faire: function, coche }], deplie }]
    // Une action avec coche (vrai ou faux) est un réglage : accent quand il est actif, et les actions restent montrées.
    // actions : boutons sous la ligne, montrés par un chevron (ou d'office avec deplie) ; sans choisir, un clic sur la ligne les montre aussi
    property var elements: []
    property string vide: ""
    property string parametres: ""

    // Ligne dont les actions sont montrées, par son nom
    property string ouverte: ""
    onVisibleChanged: ouverte = ""
    onTitreChanged: ouverte = ""

    signal retour
    signal basculer
    signal ouvrirParametres

    // Hauteur du contenu seul (en-tête, liste entière, pied) : le panneau s'y réduit si elle est plus petite que la vue principale
    readonly property real hauteurContenu: haut.y + haut.height + Theme.espace.s
        + (elements.length > 0 ? liste.contentHeight : 40) + Theme.espace.s + pied.height + Theme.centre.marge

    Column {
        id: haut
        x: Theme.centre.marge
        y: Theme.centre.marge
        width: parent.width - 2 * Theme.centre.marge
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
        x: Theme.centre.marge
        y: haut.y + haut.height + Theme.espace.s
        width: haut.width + 10
        height: pied.y - y - Theme.espace.s
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        // Par le nombre de lignes : un tableau neuf recréerait tout et remonterait la liste à chaque changement (signal Wi-Fi)
        model: root.elements.length
        T.ScrollBar.vertical: BarreDefilement {}
        delegate: Column {
            id: element
            required property int index
            readonly property var e: root.elements[index] ?? ({})
            readonly property var actions: e.actions ?? []
            readonly property bool deplie: actions.length > 0 && (e.deplie || root.ouverte === e.nom)
            width: haut.width
            function basculer() {
                root.ouverte = root.ouverte === e.nom ? "" : e.nom;
            }
            LigneMenu {
                width: parent.width
                texte: element.e.nom ?? ""
                icone: element.e.icone ?? ""
                etat: element.e.etat ?? ""
                protege: element.e.protege ?? false
                coche: element.e.coche ?? false
                rightPadding: chevron.visible ? 44 : 12
                onClicked: element.e.choisir ? element.e.choisir() : element.basculer()
                BoutonRond {
                    id: chevron
                    visible: element.actions.length > 0 && !element.e.deplie
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 32
                    implicitHeight: 32
                    fond: "transparent"
                    icone: "bas"
                    rotation: element.deplie ? 180 : 0
                    Accessible.name: "Actions pour " + element.e.nom
                    onClicked: element.basculer()
                }
            }
            Flow {
                width: parent.width
                visible: element.deplie
                topPadding: Theme.espace.xs
                bottomPadding: Theme.espace.s
                leftPadding: 12
                spacing: Theme.espace.s
                Repeater {
                    model: element.deplie ? element.actions : []
                    Bouton {
                        required property var modelData
                        implicitHeight: 32
                        leftPadding: Theme.espace.m
                        rightPadding: Theme.espace.m
                        readonly property bool reglage: modelData.coche !== undefined
                        fond: modelData.coche ? Theme.accent : Theme.bouton
                        Accessible.checkable: reglage
                        Accessible.checked: modelData.coche ?? false
                        contentItem: Texte {
                            text: modelData.nom
                            color: modelData.coche ? Theme.surAccent : Theme.texte
                            verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: {
                            if (!reglage)
                                root.ouverte = "";
                            modelData.faire();
                        }
                    }
                }
            }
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
        x: Theme.centre.marge
        y: parent.height - Theme.centre.marge - height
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
