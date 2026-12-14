import QtQuick
import qs
import qs.composants

// Menu déplié sous la ligne de son bouton, sur les 2 colonnes :
// carte arrondie 24, en-tête icône ronde (accent si actif) + titre 20 px,
// lignes de 36 px avec coche, séparateur, lien « Paramètres … ».
Rectangle {
    id: root

    property string icone
    property string titre
    property string sousTitre
    property bool actif: false
    // [{ nom, indice, coche, choisir: function }]
    property var elements: []
    property string parametres
    property string vide: ""
    signal ouvrirParametres

    implicitHeight: colonne.implicitHeight + 24
    radius: Theme.centre.menuArrondi
    color: Theme.carte

    Column {
        id: colonne
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 2

        Row {
            spacing: 12
            bottomPadding: 12
            Rectangle {
                width: 40
                height: 40
                radius: 20
                color: root.actif ? Theme.accent : Theme.bouton
                Icone {
                    anchors.centerIn: parent
                    nom: root.icone
                    taille: 20
                    couleur: root.actif ? Theme.surAccent : Theme.texte
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Texte {
                    text: root.titre
                    font.pixelSize: Theme.centre.menuTitre
                    font.weight: Theme.poidsFort
                }
                Texte {
                    visible: text !== ""
                    text: root.sousTitre
                    font.pixelSize: Theme.taille.secondaire
                    font.weight: Theme.poidsFort
                    color: Theme.texteDiscret
                }
            }
        }

        Texte {
            visible: root.elements.length === 0 && root.vide !== ""
            x: 12
            height: Theme.centre.menuLigne
            text: root.vide
            color: Theme.texteDiscret
        }

        Repeater {
            model: root.elements
            LigneMenu {
                required property var modelData
                width: colonne.width
                texte: modelData.nom
                indice: modelData.indice ?? ""
                coche: modelData.coche ?? false
                onClicked: modelData.choisir()
            }
        }

        Item {
            visible: root.parametres !== ""
            width: parent.width
            height: 13
            Rectangle {
                x: 12
                y: 6
                width: parent.width - 24
                height: 1
                color: Theme.separateur
            }
        }

        LigneMenu {
            visible: root.parametres !== ""
            width: colonne.width
            texte: root.parametres
            onClicked: root.ouvrirParametres()
        }
    }
}
