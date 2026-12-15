import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Sélecteur de fond d'écran (Super+Maj+W) : panneau centré 640 px, vignettes à la forme de l'écran.
// Comme GNOME, un clic applique le fond tout de suite (fondu sur le bureau, puis matugen recolore) ;
// le panneau reste ouvert pour comparer. Échap ou clic à côté pour fermer.
PanelWindow {
    id: fenetre

    readonly property bool ouvert: Fonds.selecteurOuvert

    screen: Etat.ecranActif
    visible: ouvert || panneau.opacity > 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-niri-fonds"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Anneau clavier seulement quand on navigue au clavier (jamais au clic)
    property bool auClavier: false

    onOuvertChanged: {
        if (ouvert) {
            Fonds.actualiser();
            auClavier = false;
            grille.currentIndex = Math.max(Fonds.images.indexOf(Fonds.actuel), 0);
            grille.positionViewAtIndex(grille.currentIndex, GridView.Contain);
            grille.forceActiveFocus();
        }
    }

    function fermer() {
        Fonds.selecteurOuvert = false;
    }

    function nom(chemin) {
        if (chemin === Fonds.lune)
            return "La lune";
        return chemin.slice(chemin.lastIndexOf("/") + 1).replace(/\.[^.]+$/, "");
    }

    readonly property real rapport: screen ? screen.width / Math.max(screen.height, 1) : 16 / 10

    MouseArea {
        anchors.fill: parent
        onClicked: fenetre.fermer()
    }

    Panneau {
        id: panneau
        ouvert: fenetre.ouvert
        anchors.centerIn: parent

        Column {
            width: 640

            // En-tête : titre + nom du fond actuel ; à droite, le dossier où ajouter des images
            Item {
                width: parent.width
                height: 64
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: dossier.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    Texte {
                        width: parent.width
                        text: "Fond d'écran"
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: parent.width
                        text: fenetre.nom(Fonds.actuel)
                        font.pixelSize: Theme.taille.secondaire
                        color: Theme.texteSecondaire
                    }
                }
                BoutonRond {
                    id: dossier
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    icone: "dossier"
                    onClicked: {
                        const d = Fonds.chemin(Config.dossiersFonds[0] ?? "~/Images");
                        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", d]);
                        fenetre.fermer();
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.separateur
            }

            // Vignettes : 3 colonnes, 3 rangées visibles au plus, puis défilement
            GridView {
                id: grille
                readonly property int marge: Theme.espace.m
                readonly property real hauteurVignette: Math.round((cellWidth - 2 * Theme.espace.s) / fenetre.rapport)
                x: marge
                width: parent.width - 2 * marge
                height: Math.min(Math.ceil(count / 3), 3) * cellHeight + 2 * marge
                topMargin: marge
                bottomMargin: marge
                cellWidth: Math.floor(width / 3)
                cellHeight: hauteurVignette + 2 * Theme.espace.s
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: Fonds.images
                highlightMoveDuration: 0
                keyNavigationEnabled: true
                T.ScrollBar.vertical: BarreDefilement {}

                Keys.onPressed: evenement => {
                    if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Tab].includes(evenement.key))
                        fenetre.auClavier = true;
                    if (evenement.key === Qt.Key_Tab) {
                        moveCurrentIndexRight();
                        evenement.accepted = true;
                    }
                }
                Keys.onReturnPressed: Fonds.choisir(Fonds.images[currentIndex])
                Keys.onEnterPressed: Fonds.choisir(Fonds.images[currentIndex])
                Keys.onSpacePressed: Fonds.choisir(Fonds.images[currentIndex])
                Keys.onEscapePressed: fenetre.fermer()

                delegate: Item {
                    id: cellule
                    required property string modelData
                    required property int index
                    readonly property bool actuel: modelData === Fonds.actuel
                    // Arrondi concentrique : le panneau (20) moins la marge jusqu'à la vignette
                    readonly property real arrondi: Theme.interieur(Theme.arrondi.panneau, grille.marge + Theme.espace.s)
                    width: grille.cellWidth
                    height: grille.cellHeight

                    ClippingRectangle {
                        id: vignette
                        anchors.fill: parent
                        anchors.margins: Theme.espace.s
                        radius: cellule.arrondi
                        color: Theme.inactif
                        scale: souris.pressed ? 0.97 : 1
                        Behavior on scale {
                            NumberAnimation {
                                duration: 120
                            }
                        }

                        Image {
                            anchors.fill: parent
                            source: Theme.source(cellule.modelData)
                            sourceSize.width: 2 * vignette.width
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity {
                                Anim {}
                            }
                        }
                        // Survol : léger voile clair, comme les autres boutons du shell
                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(1, 1, 1, 0.12)
                            visible: souris.containsMouse
                        }
                    }

                    // Fond actuel : pastille accent avec une coche, dans le coin
                    Rectangle {
                        visible: cellule.actuel
                        anchors.right: vignette.right
                        anchors.bottom: vignette.bottom
                        anchors.margins: Theme.espace.s
                        width: 20
                        height: 20
                        radius: width / 2
                        color: Theme.accent
                        Icone {
                            anchors.centerIn: parent
                            nom: "coche"
                            taille: 12
                            couleur: Theme.surAccent
                        }
                    }

                    // Contour clavier : 2 px accent, décalé de 2 px
                    Rectangle {
                        visible: fenetre.auClavier && grille.currentIndex === cellule.index
                        anchors.fill: vignette
                        anchors.margins: -4
                        radius: cellule.arrondi + 4
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.accent
                    }

                    MouseArea {
                        id: souris
                        anchors.fill: vignette
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: fenetre.auClavier = false
                        onClicked: {
                            grille.currentIndex = cellule.index;
                            Fonds.choisir(cellule.modelData);
                        }
                    }
                }
            }

            // Aucune image à soi : où les mettre
            Texte {
                visible: Fonds.images.length <= 1
                x: 24
                width: parent.width - 48
                height: visible ? 32 : 0
                wrapMode: Text.WordWrap
                text: "Ajoutez des images dans « " + (Config.dossiersFonds[0] ?? "~/Images") + " » (bouton dossier en haut à droite)."
                font.pixelSize: Theme.taille.secondaire
                color: Theme.texteSecondaire
            }

            // Aide clavier en pied
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.separateur
            }
            Item {
                width: parent.width
                height: 40
                Row {
                    height: parent.height
                    leftPadding: 22
                    spacing: 18
                    Repeater {
                        model: [["←→↑↓", "Naviguer"], ["↵", "Choisir"], ["Échap", "Fermer"]]
                        Row {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Texte {
                                text: modelData[0]
                                font.pixelSize: Theme.taille.secondaire
                                font.weight: Theme.poidsFort
                            }
                            Texte {
                                text: modelData[1]
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }
                }
                Texte {
                    visible: Config.commandeCouleurs.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Les couleurs suivent le fond"
                    font.pixelSize: Theme.taille.secondaire
                    color: Theme.texteSecondaire
                }
            }
        }
    }
}
