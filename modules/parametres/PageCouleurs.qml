import QtQuick
import qs
import qs.services
import qs.composants

// Page « Couleurs » : thème, et accent tiré du fond d'écran ou choisi
Page {
    id: page

    readonly property var themes: [
        { id: "sombre", nom: "Sombre" },
        { id: "mixte", nom: "Mixte" },
        { id: "clair", nom: "Clair" }
    ]
    readonly property var noms: ["Corail", "Pétrole", "Bleu", "Ocre"]

    Row {
        id: cartes
        width: parent.width
        spacing: Theme.espace.l
        Repeater {
            model: page.themes
            Bouton {
                id: carte
                required property var modelData
                readonly property bool choisi: Theme.mode === modelData.id
                readonly property bool clair: modelData.id === "clair"
                width: (cartes.width - 2 * cartes.spacing) / 3
                arrondi: Theme.arrondi.fenetre
                fondSurvol: "transparent"
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.nom
                Accessible.checked: choisi
                onClicked: Config.theme = modelData.id
                contentItem: Column {
                    spacing: 10
                    Item {
                        width: carte.width
                        height: 128
                        Vignette {
                            anchors.fill: parent
                            // Choisi : un filet du fond de la fenêtre le sépare de son cadre
                            anchors.margins: carte.choisi ? 5 : 0
                            radius: carte.choisi ? Theme.interieur(Theme.arrondi.fenetre, 5) : Theme.arrondi.fenetre
                            chemin: Fonds.actuel
                            // Une fenêtre, et la pastille ouverte
                            Rectangle {
                                x: 14
                                y: 32
                                width: parent.width - 28
                                height: parent.height - y - 8
                                radius: 6
                                color: carte.modelData.id === "sombre" ? "#1B1C21" : "#FFFFFF"
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 6
                                width: 80
                                height: 40
                                radius: 8
                                color: Theme.fondPanneau(carte.clair)
                                Repeater {
                                    model: [1, 0.6, 0.8]
                                    Rectangle {
                                        required property real modelData
                                        required property int index
                                        x: 8
                                        y: 8 + 9 * index
                                        width: 64 * modelData
                                        height: 4
                                        radius: 2
                                        color: index === 0 ? Theme.accent : carte.clair ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.15)
                                    }
                                }
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            visible: carte.choisi
                            radius: Theme.arrondi.fenetre
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accent
                        }
                    }
                    Texte {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: carte.modelData.nom
                        font.weight: carte.choisi ? Theme.poidsFort : Theme.poidsNormal
                    }
                }
            }
        }
    }

    Groupe {
        titre: "Accent"
        LigneCouleursAuto {
            premiere: true
            titre: "Suivre le fond d’écran"
            sousTitre: "Accent et panneaux tirés de l’image"
        }
        LigneBloc {
            visible: !Config.couleursAuto
            titre: "Couleur"
            Row {
                spacing: Theme.espace.m
                Repeater {
                    model: Theme.accents
                    Bouton {
                        id: couleur
                        required property string modelData
                        required property int index
                        readonly property bool choisie: Qt.colorEqual(Config.accent, modelData)
                        width: 32
                        height: 32
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: page.noms[index]
                        Accessible.checked: choisie
                        onClicked: Config.accent = modelData
                        contentItem: Item {
                            Rectangle {
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                radius: height / 2
                                color: couleur.modelData
                            }
                            Icone {
                                anchors.centerIn: parent
                                visible: couleur.choisie
                                nom: "coche"
                                taille: 14
                                couleur: "#FFFFFF"
                            }
                        }
                    }
                }
            }
        }
    }
}
