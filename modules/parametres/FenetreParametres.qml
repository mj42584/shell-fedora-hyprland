import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Paramètres du shell (planche « Paramètres ») : rubriques à gauche, page à droite. Couleurs des panneaux : c'est une fenêtre du shell.
FloatingWindow {
    id: fenetre

    title: Langue.tr("Paramètres du shell")
    implicitWidth: 980
    implicitHeight: 700
    minimumSize: Qt.size(820, 560)
    color: Theme.panneau
    onClosed: fermer()

    function fermer() {
        Maj.terminer();
        Etat.parametres = "";
    }

    readonly property var rubriques: [
        { id: "fond", nom: Langue.tr("Fond d’écran"), icone: "preferences-desktop-wallpaper", page: pageFond },
        { id: "couleurs", nom: Langue.tr("Couleurs"), icone: "applications-graphics", page: pageCouleurs },
        { id: "icones", nom: Langue.tr("Icônes et curseur"), icone: "souris", page: pageIcones },
        { id: "pastille", nom: Langue.tr("Pastille"), icone: "list-remove", page: pagePastille },
        { id: "dock", nom: Langue.tr("Dock"), icone: "view-app-grid", page: pageDock },
        { id: "lanceur", nom: Langue.tr("Lanceur"), icone: "chercher", page: pageLanceur },
        { id: "notifs", nom: Langue.tr("Notifications"), icone: "notifications", page: pageNotifs },
        { id: "reseau", nom: Langue.tr("Réseau"), icone: "wifi", page: pageReseau },
        { id: "verrou", nom: Langue.tr("Verrouillage et veille"), icone: "cadenas", page: pageVerrou },
        { id: "connexion", nom: Langue.tr("Écran de connexion"), icone: "utilisateur", page: pageConnexion },
        { id: "langue", nom: Langue.tr("Langue"), icone: "preferences-desktop-locale", page: pageLangue },
        { id: "defauts", nom: Langue.tr("Logiciels par défaut"), icone: "preferences-desktop-default-applications", page: pageDefauts },
        { id: "raccourcis", nom: Langue.tr("Raccourcis"), icone: "input-keyboard", page: pageRaccourcis },
        { id: "maj", nom: Langue.tr("Mises à jour"), icone: "software-update-available", page: pageMaj }
    ]
    // Colonne étroite de Hyprland : les rubriques se réduisent à leurs icônes
    readonly property bool etroite: width < minimumSize.width
    readonly property var rubrique: rubriques.find(r => r.id === Etat.parametres) ?? rubriques[0]

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: fenetre.fermer()

        Rectangle {
            id: menu
            width: fenetre.etroite ? 56 : 224
            height: parent.height
            color: Theme.inactif
            Texte {
                visible: !fenetre.etroite
                x: 20
                height: 52
                text: Langue.tr("Paramètres du shell")
                font.pixelSize: Theme.taille.libelle
                font.weight: Theme.poidsFort
            }
            Flickable {
                x: Theme.espace.s
                y: 52
                width: parent.width - 2 * Theme.espace.s
                height: parent.height - y
                contentHeight: rubriquesMenu.height + Theme.espace.s
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                Column {
                    id: rubriquesMenu
                    width: parent.width
                    spacing: 2
                    Repeater {
                        model: fenetre.rubriques
                        Bouton {
                            id: rubrique
                            required property var modelData
                            readonly property bool choisie: fenetre.rubrique.id === modelData.id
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
                                    visible: !fenetre.etroite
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
        }

        Item {
            anchors.left: menu.right
            anchors.right: parent.right
            height: parent.height
            Texte {
                x: 32
                height: 52
                text: fenetre.rubrique.nom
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
                Accessible.name: Langue.tr("Fermer")
                onClicked: fenetre.fermer()
            }
            Loader {
                id: page
                y: 52
                width: parent.width
                height: parent.height - y
                focus: true
                sourceComponent: fenetre.rubrique.page
                onLoaded: arrivee.restart()
                Anim {
                    id: arrivee
                    target: page
                    property: "opacity"
                    from: 0
                    to: 1
                }
            }
        }
    }

    Component {
        id: pageFond
        PageFond {}
    }
    Component {
        id: pageCouleurs
        PageCouleurs {}
    }
    Component {
        id: pageIcones
        PageIcones {}
    }
    Component {
        id: pagePastille
        PagePastille {}
    }
    Component {
        id: pageDock
        PageDock {}
    }
    Component {
        id: pageLanceur
        PageLanceur {}
    }
    Component {
        id: pageNotifs
        PageNotifs {}
    }
    Component {
        id: pageReseau
        PageReseau {}
    }
    Component {
        id: pageVerrou
        PageVerrou {}
    }
    Component {
        id: pageConnexion
        PageConnexion {}
    }
    Component {
        id: pageLangue
        PageLangue {}
    }
    Component {
        id: pageDefauts
        PageDefauts {}
    }
    Component {
        id: pageRaccourcis
        PageRaccourcis {}
    }
    Component {
        id: pageMaj
        PageMaj {}
    }
}
