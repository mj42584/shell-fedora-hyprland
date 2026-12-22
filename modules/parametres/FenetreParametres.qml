import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Paramètres du shell (planche « Paramètres ») : rubriques à gauche, page à droite. Couleurs des panneaux : c'est une fenêtre du shell.
FloatingWindow {
    id: fenetre

    title: "Paramètres du shell"
    implicitWidth: 980
    implicitHeight: 700
    minimumSize: Qt.size(820, 480)
    color: Theme.panneau
    onClosed: fermer()

    function fermer() {
        Maj.terminer();
        Etat.parametres = "";
    }

    readonly property var rubriques: [
        { id: "fond", nom: "Fond d’écran", icone: "preferences-desktop-wallpaper" },
        { id: "maj", nom: "Mises à jour", icone: "software-update-available" }
    ]

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: fenetre.fermer()

        Rectangle {
            id: menu
            width: 224
            height: parent.height
            color: Theme.inactif
            Texte {
                x: 20
                height: 52
                text: "Paramètres du shell"
                font.pixelSize: Theme.taille.libelle
                font.weight: Theme.poidsFort
            }
            Column {
                x: Theme.espace.s
                y: 52
                width: parent.width - 2 * Theme.espace.s
                spacing: 2
                Repeater {
                    model: fenetre.rubriques
                    Bouton {
                        id: rubrique
                        required property var modelData
                        readonly property bool choisie: Etat.parametres === modelData.id
                        width: parent.width
                        height: 40
                        leftPadding: Theme.espace.m
                        arrondi: Theme.interieur(Theme.arrondi.fenetre, Theme.espace.xs)
                        fond: choisie ? Theme.accent : "transparent"
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.nom
                        Accessible.selected: choisie
                        onClicked: Etat.parametres = modelData.id
                        contentItem: Row {
                            spacing: Theme.espace.m
                            Icone {
                                anchors.verticalCenter: parent.verticalCenter
                                nom: rubrique.modelData.icone
                                couleur: rubrique.choisie ? Theme.surAccent : Theme.texte
                            }
                            Texte {
                                anchors.verticalCenter: parent.verticalCenter
                                text: rubrique.modelData.nom
                                font.weight: rubrique.choisie ? Theme.poidsFort : Theme.poidsNormal
                                color: rubrique.choisie ? Theme.surAccent : Theme.texte
                            }
                        }
                    }
                }
            }
        }

        Item {
            anchors.left: menu.right
            anchors.right: parent.right
            height: parent.height
            Texte {
                x: 32
                height: 52
                text: fenetre.rubriques.find(r => r.id === Etat.parametres)?.nom ?? ""
                font.pixelSize: Theme.taille.libelle
                font.weight: Theme.poidsFort
            }
            BoutonRond {
                anchors.right: parent.right
                anchors.rightMargin: Theme.espace.m
                y: Theme.espace.m
                implicitWidth: 28
                implicitHeight: 28
                icone: "fermer"
                Accessible.name: "Fermer"
                onClicked: fenetre.fermer()
            }
            Loader {
                y: 52
                width: parent.width
                height: parent.height - y
                focus: true
                sourceComponent: Etat.parametres === "maj" ? pageMaj : pageFond
            }
        }
    }

    Component {
        id: pageFond
        PageFond {}
    }
    Component {
        id: pageMaj
        PageMaj {}
    }
}
