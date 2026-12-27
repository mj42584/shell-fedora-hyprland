import QtQuick
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.composants

// Page « Lecture » de la pastille (20 déc., planche « Pastille ouverte : pages verticales ») : le lecteur en grand.
// Pochette 120, appli · état, titre, artiste, album ; progression avec les temps ; ⏮ ⏯ (56, accent) ⏭ ;
// volume du lecteur et sortie son ; puis le choix du lecteur s'il y en a plusieurs.
Item {
    id: root

    readonly property var lecteur: Media.actif
    readonly property bool avecDuree: !!lecteur && lecteur.lengthSupported && lecteur.length > 0

    implicitWidth: Theme.centre.largeur
    implicitHeight: colonne.y + colonne.implicitHeight + Theme.centre.marge

    // La position MPRIS ne se met pas à jour seule : relue chaque seconde pendant la lecture
    Timer {
        running: root.visible && root.avecDuree && root.lecteur.isPlaying
        interval: 1000
        repeat: true
        onTriggered: root.lecteur.positionChanged()
    }

    Column {
        id: colonne
        x: Theme.centre.marge
        y: Theme.espace.s
        width: parent.width - 2 * Theme.centre.marge
        spacing: Theme.espace.l

        Row {
            width: parent.width
            spacing: Theme.espace.l

            Rectangle {
                width: 120
                height: 120
                radius: Theme.arrondi.fenetre
                color: Theme.inactif
                clip: true
                Icone {
                    anchors.centerIn: parent
                    visible: pochette.status !== Image.Ready
                    nom: "audio-x-generic"
                    taille: 48
                    couleur: Theme.texteDiscret
                }
                Image {
                    id: pochette
                    anchors.fill: parent
                    source: root.lecteur?.trackArtUrl ?? ""
                    sourceSize: Qt.size(240, 240)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            Column {
                width: parent.width - 120 - Theme.espace.l
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espace.xs
                Texte {
                    width: parent.width
                    text: (root.lecteur?.identity ?? "") + "  ·  " + (root.lecteur?.isPlaying ? Langue.tr("Lecture en cours") : Langue.tr("En pause"))
                    font.pixelSize: Theme.taille.secondaire
                    color: Theme.texteDiscret
                }
                Texte {
                    width: parent.width
                    text: root.lecteur?.trackTitle || root.lecteur?.identity || ""
                    font.pixelSize: Theme.taille.dialogue
                    font.weight: Theme.poidsFort
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
                Texte {
                    width: parent.width
                    visible: text !== ""
                    text: root.lecteur?.trackArtist ?? ""
                    color: Theme.texteSecondaire
                }
                Texte {
                    width: parent.width
                    visible: text !== ""
                    text: root.lecteur?.trackAlbum ?? ""
                    color: Theme.texteSecondaire
                }
            }
        }

        // Progression (cachée sans durée, pour une radio) ; un clic y place la lecture si le lecteur le permet
        Column {
            visible: root.avecDuree
            width: parent.width
            spacing: 2
            Item {
                id: piste
                width: parent.width
                height: 20
                Rectangle {
                    width: parent.width
                    height: Theme.centre.piste
                    radius: height / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.inactif
                }
                Rectangle {
                    width: root.avecDuree ? parent.width * Math.min(1, (root.lecteur?.position ?? 0) / root.lecteur.length) : 0
                    height: Theme.centre.piste
                    radius: height / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.accent
                }
                TapHandler {
                    enabled: !!root.lecteur && root.lecteur.canSeek && root.lecteur.positionSupported
                    onTapped: point => root.lecteur.position = root.lecteur.length * point.position.x / piste.width
                }
            }
            Item {
                width: parent.width
                height: debut.implicitHeight
                Texte {
                    id: debut
                    text: Media.mmss(root.lecteur?.position ?? 0)
                    font.pixelSize: Theme.taille.secondaire
                    font.features: ({ "tnum": 1 })
                    color: Theme.texteDiscret
                }
                Texte {
                    anchors.right: parent.right
                    text: Media.mmss(root.lecteur?.length ?? 0)
                    font.pixelSize: Theme.taille.secondaire
                    font.features: ({ "tnum": 1 })
                    color: Theme.texteDiscret
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.espace.xl
            BoutonRond {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 44
                implicitHeight: 44
                tailleIcone: 20
                fond: "transparent"
                icone: "media-skip-backward"
                enabled: !!root.lecteur && root.lecteur.canGoPrevious
                opacity: enabled ? 1 : 0.35
                Accessible.name: Langue.tr("Morceau précédent")
                onClicked: Media.precedent()
            }
            Bouton {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 56
                implicitHeight: 56
                fond: Theme.accent
                fondSurvol: Qt.rgba(1, 1, 1, 0.12)
                enabled: !!root.lecteur && root.lecteur.canTogglePlaying
                Accessible.name: root.lecteur?.isPlaying ? Langue.tr("Mettre en pause") : Langue.tr("Lire")
                onClicked: Media.basculer()
                contentItem: Item {
                    Icone {
                        anchors.centerIn: parent
                        nom: root.lecteur?.isPlaying ? "media-playback-pause" : "media-playback-start"
                        taille: 20
                        couleur: Theme.surAccent
                    }
                }
            }
            BoutonRond {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 44
                implicitHeight: 44
                tailleIcone: 20
                fond: "transparent"
                icone: "media-skip-forward"
                enabled: !!root.lecteur && root.lecteur.canGoNext
                opacity: enabled ? 1 : 0.35
                Accessible.name: Langue.tr("Morceau suivant")
                onClicked: Media.suivant()
            }
        }

        // Volume du lecteur (s'il le donne) et sortie son (ouvre la sous-page des Réglages)
        Row {
            width: parent.width
            spacing: Theme.espace.m
            Item {
                width: 16
                height: 32
                visible: curseurVolume.visible
                Icone {
                    anchors.centerIn: parent
                    nom: "audio-volume-high"
                }
            }
            Curseur {
                id: curseurVolume
                visible: !!root.lecteur && root.lecteur.volumeSupported
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 16 - sortie.width - 2 * Theme.espace.m
                value: root.lecteur?.volume ?? 0
                onMoved: if (root.lecteur?.canControl) root.lecteur.volume = value
                Accessible.name: Langue.tr("Volume du lecteur")
            }
            Bouton {
                id: sortie
                height: 32
                leftPadding: Theme.espace.m
                rightPadding: Theme.espace.s
                fond: Theme.bouton
                Accessible.name: Langue.tr("Sortie son : %1", Audio.sortie ? Audio.nomNoeud(Audio.sortie) : Langue.tr("aucune"))
                onClicked: {
                    Etat.panneau = "centre";
                    Etat.page = "son";
                }
                contentItem: Row {
                    spacing: 6
                    Texte {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 160)
                        text: Audio.sortie ? Audio.nomNoeud(Audio.sortie) : Langue.tr("Sortie son")
                        font.pixelSize: Theme.taille.secondaire
                        elide: Text.ElideRight
                    }
                    Icone {
                        anchors.verticalCenter: parent.verticalCenter
                        nom: "droite"
                        taille: 12
                    }
                }
            }
        }

        // Plusieurs lecteurs : le choix (gardé tant que le lecteur est là)
        Column {
            visible: Media.lecteurs.length > 1
            width: parent.width
            spacing: Theme.espace.l
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.separateur
            }
            Flow {
                width: parent.width
                spacing: Theme.espace.s
                Repeater {
                    model: Media.lecteurs
                    Bouton {
                        required property var modelData
                        readonly property bool choisi: modelData === root.lecteur
                        height: 32
                        leftPadding: Theme.espace.m
                        rightPadding: Theme.espace.m
                        fond: choisi ? Theme.zoneOuverte : Theme.bouton
                        Accessible.role: Accessible.RadioButton
                        Accessible.checked: choisi
                        Accessible.name: modelData.identity
                        onClicked: Media.choisi = modelData
                        contentItem: Texte {
                            text: modelData.identity
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                            color: choisi ? Theme.texte : Theme.texteSecondaire
                        }
                    }
                }
            }
        }
    }
}
