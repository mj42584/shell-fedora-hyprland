import QtQuick
import Quickshell.Io
import qs
import qs.services
import qs.composants

// Page « Couleurs » : thème, puis couleurs tirées du fond d'écran, d'une palette prête ou personnalisées
Page {
    id: page

    readonly property var themes: [
        { id: "sombre", nom: Langue.tr("Sombre") },
        { id: "mixte", nom: Langue.tr("Mixte") },
        { id: "clair", nom: Langue.tr("Clair") }
    ]
    readonly property string source: Config.couleursAuto ? "fond" : Config.palette !== "" ? "palette" : "perso"
    // Dernière palette prête, reprise quand on y revient
    property string dernierePalette: Config.palette || "corail"

    function choisirSource(id) {
        if (Config.palette !== "")
            dernierePalette = Config.palette;
        if (id !== "fond")
            Config.palette = id === "palette" ? dernierePalette : "";
        Config.couleursAuto = id === "fond";
        // Le fond a pu changer pendant qu'elles ne le suivaient pas
        if (id === "fond")
            Fonds.recolorer();
    }

    // Choix d'une couleur : la boîte de dialogue de GNOME, par zenity ; `cle` est son nom dans Config
    Process {
        id: dialogue
        property string cle
        function demander(titre, cle, couleur) {
            dialogue.cle = cle;
            command = ["zenity", "--color-selection", "--title=" + titre, "--color=" + couleur];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const c = text.match(/\d+/g);   // « rgb(187,79,79) » ; vide : annulé
                if (c?.length >= 3)
                    Config[dialogue.cle] = Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1).toString();
            }
        }
    }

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
        titre: Langue.tr("Couleurs")
        LigneBloc {
            premiere: true
            titre: Langue.tr("Accent et panneaux")
            Segments {
                choix: [{ id: "fond", nom: Langue.tr("Fond d’écran") }, { id: "palette", nom: Langue.tr("Palettes") }, { id: "perso", nom: Langue.tr("Personnalisées") }]
                valeur: page.source
                onChoisi: id => page.choisirSource(id)
            }
        }
        LigneBloc {
            visible: page.source === "perso"
            titre: Langue.tr("Accent")
            Pastille {
                color: Config.accent
            }
            BoutonPilule {
                texte: Langue.tr("Changer…")
                enabled: !dialogue.running
                onClicked: dialogue.demander(Langue.tr("Accent"), "accent", Config.accent)
            }
        }
        LigneBloc {
            visible: page.source === "perso"
            titre: Langue.tr("Teinte des panneaux")
            sousTitre: Langue.tr("Assombrie ou éclaircie selon le thème")
            BoutonPilule {
                visible: Config.panneau !== ""
                texte: Langue.tr("Par défaut")
                onClicked: Config.panneau = ""
            }
            Pastille {
                color: Theme.panneau
            }
            BoutonPilule {
                texte: Langue.tr("Changer…")
                enabled: !dialogue.running
                onClicked: dialogue.demander(Langue.tr("Teinte des panneaux"), "panneau", Config.panneau || Theme.panneau.toString())
            }
        }
    }

    component Pastille: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        radius: height / 2
        border.width: 1
        border.color: Theme.separateur
    }

    Grid {
        id: grille
        visible: page.source === "palette"
        width: parent.width
        columns: 4
        spacing: Theme.espace.m
        Repeater {
            model: Theme.palettes
            Bouton {
                id: palette
                required property var modelData
                readonly property bool choisie: Config.palette === modelData.id
                width: (grille.width - 3 * grille.spacing) / 4
                height: 72
                arrondi: Theme.arrondi.fenetre
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.nom
                Accessible.checked: choisie
                onClicked: Config.palette = modelData.id
                // La carte montre le fond des panneaux et l'accent de la palette
                contentItem: Rectangle {
                    radius: palette.arrondi
                    color: Theme.shellClair ? palette.modelData.clair.panneau : palette.modelData.sombre.panneau
                    border.width: palette.choisie ? 2 : 1
                    border.color: palette.choisie ? Theme.accent : Theme.panneauBordure
                    Rectangle {
                        id: rond
                        x: Theme.espace.m
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        radius: height / 2
                        color: palette.modelData.accent
                        Icone {
                            anchors.centerIn: parent
                            visible: palette.choisie
                            nom: "coche"
                            taille: 14
                            couleur: "#FFFFFF"
                        }
                    }
                    Texte {
                        anchors.left: rond.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: palette.modelData.nom
                        font.weight: palette.choisie ? Theme.poidsFort : Theme.poidsNormal
                    }
                }
            }
        }
    }
}
