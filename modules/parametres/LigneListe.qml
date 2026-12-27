import QtQuick
import QtQuick.Templates as T
import qs
import qs.composants

// Réglage à choisir dans une liste déroulante : [{ id, nom }], `cle` est son nom dans Config ; sans `cle`, donner `valeur` et suivre `choisi`
LigneBloc {
    id: root
    property string cle
    property var choix: []
    property var valeur: Config[cle]
    property int largeur: 220   // de la liste ouverte
    signal choisi(var id)

    T.ComboBox {
        id: liste
        model: root.choix
        textRole: "nom"
        currentIndex: root.choix.findIndex(c => c.id === root.valeur)
        onActivated: i => {
            if (root.cle)
                Config[root.cle] = root.choix[i].id;
            root.choisi(root.choix[i].id);
        }
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        opacity: enabled ? 1 : 0.5
        implicitWidth: texteValeur.implicitWidth + 46
        implicitHeight: 34
        Accessible.name: root.titre

        contentItem: Texte {
            id: texteValeur
            leftPadding: 14
            verticalAlignment: Text.AlignVCenter
            // Réglé à la main sur une autre valeur dans config.json : on la montre telle quelle
            text: liste.currentIndex >= 0 ? liste.displayText : root.valeur
        }
        indicator: Icone {
            x: liste.width - width - 12
            anchors.verticalCenter: parent.verticalCenter
            nom: "bas"
            taille: 12
        }
        background: Rectangle {
            radius: Theme.interieur(Theme.arrondi.bloc, 6)
            color: liste.hovered || liste.down ? Theme.boutonSurvol : Theme.bouton
            Behavior on color {
                AnimCouleur {}
            }
            AnneauFocus {
                cible: liste
                arrondi: parent.radius
            }
        }
        popup: T.Popup {
            x: liste.width - width
            y: liste.height + 4
            width: root.largeur
            height: Math.min(entrees.contentHeight, 340) + 12
            padding: 6
            margins: 8   // reste dans la fenêtre
            enter: Transition {
                Anim {
                    property: "opacity"
                    from: 0
                    to: 1
                }
            }
            exit: Transition {
                Anim {
                    ouverture: false
                    property: "opacity"
                    to: 0
                }
            }
            background: Rectangle {
                radius: Theme.interieur(Theme.arrondi.panneau, 6)
                color: Theme.panneau
                border.width: 1
                border.color: Theme.panneauBordure
            }
            contentItem: ListView {
                id: entrees
                clip: true
                model: liste.delegateModel
                currentIndex: liste.highlightedIndex
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                T.ScrollBar.vertical: BarreDefilement {}
            }
        }
        delegate: T.ItemDelegate {
            id: entree
            required property var modelData
            required property int index
            width: root.largeur - 12
            height: 34
            hoverEnabled: true
            highlighted: liste.highlightedIndex === index
            contentItem: Item {
                Texte {
                    x: 12
                    width: parent.width - 48
                    anchors.verticalCenter: parent.verticalCenter
                    text: entree.modelData.nom
                }
                Icone {
                    visible: liste.currentIndex === entree.index
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    nom: "coche"
                    taille: 14
                }
            }
            background: Rectangle {
                radius: Theme.interieur(Theme.interieur(Theme.arrondi.panneau, 6), 6)
                color: entree.highlighted ? Theme.zoneSurvol : "transparent"
            }
        }
    }
}
