import QtQuick
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.composants

// « Lecture en cours », en tête du panneau de l'heure (barre et onglet Notifications de la pastille), comme GNOME.
// Pochette, titre, artiste, ⏮ ⏯ ⏭ et la progression (cachée pour une radio, sans durée). Planche « Lecteur » de la maquette.
Rectangle {
    id: root

    readonly property var lecteur: Media.actif
    readonly property bool avecDuree: !!lecteur && lecteur.lengthSupported && lecteur.length > 0

    visible: !!lecteur
    implicitHeight: visible ? contenu.implicitHeight + 2 * Theme.espace.m : 0
    radius: Theme.interieur(Theme.arrondi.panneau, Theme.espace.l)
    color: Theme.carte

    Accessible.role: Accessible.Grouping
    Accessible.name: "Lecture en cours"

    // La position MPRIS ne se met pas à jour seule : on la relit chaque seconde pendant la lecture.
    Timer {
        running: root.visible && root.avecDuree && !!root.lecteur && root.lecteur.isPlaying
        interval: 1000
        repeat: true
        onTriggered: root.lecteur.positionChanged()
    }

    function mmss(s) {
        s = Math.max(0, Math.floor(s));
        const ms = String(Math.floor(s / 60) % 60).padStart(s >= 3600 ? 2 : 1, "0") + ":" + String(s % 60).padStart(2, "0");
        return s >= 3600 ? Math.floor(s / 3600) + ":" + ms : ms;
    }

    Column {
        id: contenu
        x: Theme.espace.m
        y: Theme.espace.m
        width: parent.width - 2 * Theme.espace.m
        spacing: Theme.espace.m

        Row {
            width: parent.width
            spacing: Theme.espace.m

            // Pochette, ou une note de musique
            Rectangle {
                width: 56
                height: 56
                radius: Theme.interieur(root.radius, Theme.espace.m)
                color: Theme.inactif
                clip: true
                Icone {
                    anchors.centerIn: parent
                    visible: pochette.status !== Image.Ready
                    nom: "audio-x-generic"
                    taille: 24
                    couleur: Theme.texteDiscret
                }
                Image {
                    id: pochette
                    anchors.fill: parent
                    source: root.lecteur?.trackArtUrl ?? ""
                    sourceSize: Qt.size(112, 112)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            Column {
                width: parent.width - 56 - boutons.width - 2 * Theme.espace.m
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Texte {
                    width: parent.width
                    text: (root.lecteur?.identity ?? "") + "  ·  " + (root.lecteur?.isPlaying ? "Lecture en cours" : "En pause")
                    font.pixelSize: Theme.taille.secondaire
                    color: Theme.texteDiscret
                }
                Texte {
                    width: parent.width
                    text: root.lecteur?.trackTitle || root.lecteur?.identity || ""
                    font.weight: Theme.poidsFort
                }
                Texte {
                    width: parent.width
                    visible: text !== ""
                    text: [root.lecteur?.trackArtist ?? "", root.lecteur?.trackAlbum ?? ""].filter(t => t !== "").join(" · ")
                    color: Theme.texteSecondaire
                }
            }

            Row {
                id: boutons
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                BoutonRond {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 32
                    implicitHeight: 32
                    fond: "transparent"
                    icone: "media-skip-backward"
                    enabled: !!root.lecteur && root.lecteur.canGoPrevious
                    opacity: enabled ? 1 : 0.35
                    Accessible.name: "Morceau précédent"
                    onClicked: Media.precedent()
                }
                Bouton {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 40
                    implicitHeight: 40
                    fond: Theme.accent
                    fondSurvol: Qt.rgba(1, 1, 1, 0.12)
                    enabled: !!root.lecteur && root.lecteur.canTogglePlaying
                    Accessible.name: root.lecteur?.isPlaying ? "Mettre en pause" : "Lire"
                    onClicked: Media.basculer()
                    contentItem: Item {
                        Icone {
                            anchors.centerIn: parent
                            nom: root.lecteur?.isPlaying ? "media-playback-pause" : "media-playback-start"
                            couleur: Theme.surAccent
                        }
                    }
                }
                BoutonRond {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 32
                    implicitHeight: 32
                    fond: "transparent"
                    icone: "media-skip-forward"
                    enabled: !!root.lecteur && root.lecteur.canGoNext
                    opacity: enabled ? 1 : 0.35
                    Accessible.name: "Morceau suivant"
                    onClicked: Media.suivant()
                }
            }
        }

        // Progression : piste fine à l'accent ; un clic y place la lecture si le lecteur le permet
        Row {
            visible: root.avecDuree
            width: parent.width
            spacing: Theme.espace.s
            Texte {
                id: debut
                anchors.verticalCenter: parent.verticalCenter
                text: root.mmss(root.lecteur?.position ?? 0)
                font.pixelSize: Theme.taille.secondaire
                font.features: ({ "tnum": 1 })
                color: Theme.texteDiscret
            }
            Item {
                id: piste
                width: parent.width - debut.implicitWidth - fin.implicitWidth - 2 * Theme.espace.s
                height: 20
                anchors.verticalCenter: parent.verticalCenter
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
            Texte {
                id: fin
                anchors.verticalCenter: parent.verticalCenter
                text: root.mmss(root.lecteur?.length ?? 0)
                font.pixelSize: Theme.taille.secondaire
                font.features: ({ "tnum": 1 })
                color: Theme.texteDiscret
            }
        }
    }
}
