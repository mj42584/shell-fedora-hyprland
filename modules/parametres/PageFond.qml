import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Page « Fond d'écran » : aperçu du fond actuel, images du dossier (clic : appliquer), choix d'une autre image,
// dossier, et couleurs tirées de l'image ou non.
Page {
    id: page

    Component.onCompleted: Fonds.actualiser()
    // Un fond choisi hors du dossier reste visible, en tête
    readonly property var images: Fonds.images.includes(Fonds.actuel) ? Fonds.images : [Fonds.actuel].concat(Fonds.images)

    DialogueFichier {
        id: choixImage
        onChoisi: chemin => Fonds.choisir(chemin)
    }
    DialogueFichier {
        id: choixDossier
        onChoisi: chemin => Config.dossierFonds = chemin.replace(Quickshell.env("HOME") + "/", "~/")
    }

    Row {
        spacing: Theme.espace.xl
        Vignette {
            id: apercu
            width: 320
            height: 200
            chemin: Fonds.actuel
            // La pastille et deux fenêtres, aux couleurs du moment
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 5
                width: heure.width + 16
                height: 16
                radius: height / 2
                color: Theme.panneau
                Texte {
                    id: heure
                    anchors.centerIn: parent
                    text: Horloge.heure
                    font.pixelSize: 9
                    font.weight: Theme.poidsFort
                }
            }
            Rectangle {
                x: 6
                y: 26
                width: 110
                height: parent.height - y - 6
                radius: 5
                color: Theme.fenetreSecondaire
            }
            Rectangle {
                x: 122
                y: 26
                width: parent.width - x - 6
                height: parent.height - y - 6
                radius: 5
                color: Theme.fenetre
                border.width: 1.5
                border.color: Theme.accent
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: page.width - 64 - apercu.width - Theme.espace.xl
            spacing: 6
            Texte {
                width: parent.width
                text: Fonds.actuel.split("/").pop().replace(/\.[^.]+$/, "")
                font.pixelSize: Theme.taille.dialogue
                font.weight: Theme.poidsFort
            }
            Texte {
                width: parent.width
                text: "Aussi au verrouillage et à la connexion."
                color: Theme.texteSecondaire
            }
            Item {
                width: 1
                height: 4
            }
            BoutonPilule {
                texte: "Choisir une image…"
                enabled: !choixImage.running
                onClicked: choixImage.demander("Fond d’écran", choixImage.images.concat(["--filename=" + Fonds.dossier + "/"]))
            }
        }
    }

    Grid {
        id: grille
        columns: Math.max(2, Math.floor((width + spacing) / 220))
        width: parent.width
        spacing: Theme.espace.m
        Repeater {
            model: page.images
            Bouton {
                id: image
                required property string modelData
                readonly property bool choisie: modelData === Fonds.actuel
                width: (grille.width - (grille.columns - 1) * grille.spacing) / grille.columns
                height: Math.round(width * 0.6)
                arrondi: Theme.arrondi.fenetre
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.split("/").pop()
                Accessible.checked: choisie
                onClicked: Fonds.choisir(modelData)
                contentItem: Item {
                    Vignette {
                        anchors.fill: parent
                        // Choisie : un filet du fond de la fenêtre la sépare de son cadre
                        anchors.margins: image.choisie ? 5 : 0
                        radius: image.choisie ? Theme.interieur(Theme.arrondi.fenetre, 5) : Theme.arrondi.fenetre
                        chemin: image.modelData
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: image.choisie
                        radius: Theme.arrondi.fenetre
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.accent
                    }
                    Rectangle {
                        visible: image.choisie
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: Theme.espace.m
                        width: 24
                        height: 24
                        radius: height / 2
                        color: Theme.accent
                        Icone {
                            anchors.centerIn: parent
                            nom: "coche"
                            taille: 14
                            couleur: Theme.surAccent
                        }
                    }
                }
            }
        }
    }

    Bloc {
        LigneBloc {
            premiere: true
            titre: "Dossier des images"
            sousTitre: Config.dossierFonds + (Fonds.images.length === 0 ? " : aucune image trouvée" : "")
            BoutonPilule {
                texte: "Changer…"
                enabled: !choixDossier.running
                onClicked: choixDossier.demander("Dossier des images", ["--directory", "--filename=" + Fonds.dossier + "/"])
            }
        }
        LigneCouleursAuto {
            titre: "Adapter les couleurs au fond"
            sousTitre: "L’accent et les panneaux suivent l’image."
        }
    }
}
