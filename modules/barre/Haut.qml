import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.composants
import qs.modules.centre
import qs.modules.notifs

// Le haut d'un écran : barre complète ou pastille, et les panneaux qui s'ouvrent depuis elles
// (centre de contrôle, notifications + calendrier). Une seule surface par écran, transparente
// hors de la barre (masque de saisie), pour que la barre puisse se transformer en pastille
// et la pastille en centre de contrôle.
PanelWindow {
    id: fenetre

    required property ShellScreen modelData
    screen: modelData
    readonly property string sortie: modelData.name

    readonly property bool pastille: Etat.pastille
    readonly property bool panneauIci: Etat.panneau !== "" && Etat.ecranPanneau === sortie
    readonly property bool centreIci: panneauIci && Etat.panneau === "centre"
    readonly property bool notifsIci: panneauIci && Etat.panneau === "notifs"
    // En mode pastille, la pastille elle-même devient le centre de contrôle
    readonly property bool pastilleOuverte: pastille && centreIci

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: modelData.height
    color: "transparent"
    // Écart constant : en pastille, les fenêtres descendent de 8 px avec elle
    exclusiveZone: pastille ? 8 + Theme.hauteurBarre : Theme.hauteurBarre
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "shell-fedora-niri-haut"
    WlrLayershell.keyboardFocus: panneauIci ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Hors panneau, seule la barre (ou la pastille) reçoit les clics
    mask: Region {
        item: fenetre.panneauIci ? plein : fond
    }

    FocusScope {
        id: plein
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Etat.fermer()

        // Clic à côté d'un panneau : il se ferme
        MouseArea {
            anchors.fill: parent
            enabled: fenetre.panneauIci
            onClicked: Etat.fermer()
        }

        RectangularShadow {
            anchors.fill: fond
            visible: fenetre.pastille
            radius: fond.radius
            offset.y: fenetre.pastilleOuverte ? Theme.ombreY : 4
            blur: fenetre.pastilleOuverte ? Theme.ombreFlou : 12
            color: fenetre.pastilleOuverte ? Theme.ombre : Theme.alpha(Theme.ombre, 0.6)
        }

        // Le fond qui se transforme : barre → pastille → centre de contrôle
        Rectangle {
            id: fond

            readonly property real largeurPastille: 64 + (Audio.temoin !== "" ? 21 : 0) + (Notifs.point ? 24 : 0)
            // Calculée à part pour que x et largeur visent la même cible (centre fixe pendant le ressort)
            readonly property real largeurCible: !fenetre.pastille ? parent.width : fenetre.pastilleOuverte ? Theme.centre.largeur : largeurPastille

            x: fenetre.pastille ? Math.round((parent.width - largeurCible) / 2) : 0
            y: fenetre.pastille ? 8 : 0
            width: largeurCible
            height: fenetre.pastilleOuverte ? centrePastille.implicitHeight : Theme.hauteurBarre
            radius: !fenetre.pastille ? 0 : fenetre.pastilleOuverte ? Theme.centre.arrondi : Theme.hauteurBarre / 2
            color: !fenetre.pastille ? Theme.barre : fenetre.pastilleOuverte ? Theme.panneau : Theme.pastille
            border.width: fenetre.pastilleOuverte || (fenetre.pastille && Theme.shellClair) ? 1 : 0
            border.color: Theme.panneauBordure
            clip: true

            Behavior on x {
                Ressort {}
            }
            Behavior on y {
                Ressort {}
            }
            Behavior on width {
                Ressort {}
            }
            Behavior on height {
                Ressort {}
            }
            Behavior on radius {
                Ressort {}
            }
            Behavior on color {
                ColorAnimation {
                    duration: Theme.dureeOuvrir
                }
            }

            // Bordure basse de la barre claire
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.barreBordure
                visible: !fenetre.pastille
            }

            // ---- Barre complète ----
            // Fixée à l'écran pendant que le fond se rétrécit autour d'elle
            Item {
                id: barre
                x: -fond.x
                y: -fond.y
                width: fenetre.width
                height: Theme.hauteurBarre
                opacity: fenetre.pastille ? 0 : 1
                visible: opacity > 0
                Behavior on opacity {
                    Anim {
                        ouverture: !fenetre.pastille
                    }
                }

                Espaces {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.espace.m
                    anchors.verticalCenter: parent.verticalCenter
                    sortie: fenetre.sortie
                }

                // Date + heure, puis le témoin et le point : ouvre les notifications et le calendrier
                Bouton {
                    id: boutonHeure
                    anchors.centerIn: parent
                    height: 24
                    leftPadding: Theme.espace.m
                    rightPadding: Theme.espace.m
                    fond: fenetre.notifsIci ? Theme.inactif : "transparent"
                    fondSurvol: Theme.inactif
                    focusPolicy: Qt.NoFocus
                    onClicked: Etat.basculer("notifs", fenetre.sortie)
                    contentItem: Row {
                        spacing: Theme.espace.s
                        Texte {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Horloge.dateCourte + " " + Horloge.heure
                            font.weight: Theme.poidsFort
                        }
                        Temoin {
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        PointNotif {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Notifs.point
                        }
                    }
                }

                PiluleEtat {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.espace.s
                    anchors.verticalCenter: parent.verticalCenter
                    ouvert: fenetre.centreIci
                    onClicked: Etat.basculer("centre", fenetre.sortie)
                }
            }

            // ---- Pastille : l'heure, le témoin, le point ----
            MouseArea {
                id: contenuPastille
                width: fond.largeurPastille
                height: Theme.hauteurBarre
                anchors.horizontalCenter: parent.horizontalCenter
                visible: opacity > 0
                opacity: fenetre.pastille && !fenetre.pastilleOuverte ? 1 : 0
                cursorShape: Qt.PointingHandCursor
                onClicked: Etat.basculer("centre", fenetre.sortie)
                Behavior on opacity {
                    Anim {
                        ouverture: contenuPastille.opacity < 0.5
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 0
                    Texte {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Horloge.heure
                        font.weight: Theme.poidsFort
                        color: Theme.shellClair ? Theme.texte : "#FFFFFF"
                    }
                    Item {
                        visible: Audio.temoin !== ""
                        width: 21
                        height: 21
                        anchors.verticalCenter: parent.verticalCenter
                        Icone {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            nom: Audio.temoin || "micro"
                            taille: 13
                            couleur: Theme.temoin
                        }
                    }
                    Item {
                        visible: Notifs.point
                        width: 24
                        height: 21
                        anchors.verticalCenter: parent.verticalCenter
                        PointNotif {
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            // ---- Pastille ouverte : le centre de contrôle dans la même boîte ----
            CentreControle {
                id: centrePastille
                width: Theme.centre.largeur
                anchors.horizontalCenter: parent.horizontalCenter
                actif: fenetre.pastilleOuverte
                ecran: fenetre.sortie
                opacity: fenetre.pastilleOuverte ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    Anim {
                        ouverture: fenetre.pastilleOuverte
                    }
                }
            }
        }

        // ---- Panneaux de la barre complète ----
        Panneau {
            id: panneauCentre
            ouvert: fenetre.centreIci && !fenetre.pastille
            origine: Item.TopRight
            anchors.top: parent.top
            anchors.topMargin: Theme.hauteurBarre + Theme.espace.m
            anchors.right: parent.right
            anchors.rightMargin: Theme.espace.m
            arrondi: Theme.centre.arrondi
            CentreControle {
                width: Theme.centre.largeur
                actif: panneauCentre.ouvert
                ecran: fenetre.sortie
            }
        }

        Panneau {
            id: panneauNotifs
            ouvert: fenetre.notifsIci
            origine: Item.Top
            anchors.top: parent.top
            anchors.topMargin: (fenetre.pastille ? 8 : 0) + Theme.hauteurBarre + Theme.espace.m
            anchors.horizontalCenter: parent.horizontalCenter
            PanneauNotifs {
                actif: panneauNotifs.ouvert
            }
        }
    }
}
