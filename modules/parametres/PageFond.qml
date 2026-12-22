import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Page « Fond d'écran » : aperçu du fond actuel, images du dossier (clic : appliquer), choix d'une autre image,
// dossier, et couleurs tirées de l'image ou non.
Flickable {
    id: page

    contentHeight: contenu.height + 40
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    T.ScrollBar.vertical: BarreDefilement {}

    Component.onCompleted: Fonds.actualiser()
    // Un fond choisi hors du dossier reste visible, en tête
    readonly property var images: Fonds.images.includes(Fonds.actuel) ? Fonds.images : [Fonds.actuel].concat(Fonds.images)

    // Image ou dossier : la boîte de dialogue de GNOME, par zenity
    Process {
        id: dialogue
        property bool pourDossier: false
        function demander(dossier) {
            pourDossier = dossier;
            command = ["zenity", "--file-selection", "--filename=" + Fonds.dossier + "/"].concat(dossier ? ["--directory", "--title=Dossier des images"]
                : ["--title=Fond d’écran", "--file-filter=Images | *.jpg *.jpeg *.png *.webp *.avif *.JPG *.JPEG *.PNG *.WEBP *.AVIF"]);
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const chemin = text.replace(/\n$/, "");
                if (chemin === "")
                    return; // annulé
                if (dialogue.pourDossier)
                    Config.dossierFonds = chemin.replace(Quickshell.env("HOME") + "/", "~/");
                else
                    Fonds.choisir(chemin);
            }
        }
    }

    // Image recadrée aux coins arrondis, décodée à sa taille affichée
    component Vignette: ClippingRectangle {
        id: vignette
        property string chemin
        radius: Theme.arrondi.fenetre
        color: Theme.inactif
        Image {
            anchors.fill: parent
            source: Theme.source(vignette.chemin)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
        }
    }

    Column {
        id: contenu
        x: 32
        y: Theme.espace.s
        width: parent.width - 64
        spacing: Theme.espace.xl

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
                width: contenu.width - apercu.width - Theme.espace.xl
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
                    enabled: !dialogue.running
                    onClicked: dialogue.demander(false)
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
                    // Au clavier, la page suit l'image qui a le focus
                    onActiveFocusChanged: if (activeFocus) {
                        const haut = mapToItem(contenu, 0, 0).y;
                        page.contentY = Math.max(0, Math.min(Math.max(page.contentY, haut + height + 24 - page.height), haut - 8));
                    }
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
                    enabled: !dialogue.running
                    onClicked: dialogue.demander(true)
                }
            }
            LigneBloc {
                titre: "Adapter les couleurs au fond"
                sousTitre: "L’accent et les panneaux suivent l’image."
                Interrupteur {
                    checked: Config.couleursAuto
                    Accessible.name: "Adapter les couleurs au fond"
                    onToggled: {
                        Config.couleursAuto = checked;
                        checked = Qt.binding(() => Config.couleursAuto);
                        Fonds.recolorer(); // le fond a pu changer entre-temps
                    }
                }
            }
        }
    }
}
