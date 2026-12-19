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
// et la pastille en panneau.
PanelWindow {
    id: fenetre

    required property ShellScreen modelData
    screen: modelData
    readonly property string sortie: modelData?.name ?? ""

    readonly property bool pastille: Etat.pastille
    readonly property bool panneauIci: Etat.panneau !== "" && Etat.ecranPanneau === sortie
    readonly property bool centreIci: panneauIci && Etat.panneau === "centre"
    readonly property bool notifsIci: panneauIci && Etat.panneau === "notifs"
    // En mode pastille, la pastille elle-même devient le panneau (onglets Notifications / Réglages)
    readonly property bool pastilleOuverte: pastille && panneauIci
    readonly property bool deranger: Notifs.nePasDeranger

    // Plein écran (Super+Z) : barre et pastille cachées ; la souris au bord haut les fait revenir
    property bool bordSurvole: false
    readonly property bool cache: Etat.pleinEcran && !bordSurvole && !panneauIci
    // Au démarrage de la session, la barre (ou la pastille) descend depuis le haut, comme au retour du plein écran
    property bool demarre: false
    readonly property bool masque: cache || !demarre
    Timer {
        running: true
        interval: 300
        onTriggered: fenetre.demarre = true
    }
    // En plein écran, la barre part et revient au rythme des fenêtres : Niri les déplace avec son ressort
    // par défaut (raideur 800, amortissement 1 : ~250 ms, sans dépassement), approché par 250 ms OutCubic.
    // La pastille et son panneau gardent leur ressort à dépassement.
    // Le visuel suit `masque` par une copie posée APRÈS le choix de l'animation : sinon les Behavior
    // peuvent démarrer avant le changement de commeNiri et garder le ressort lent de la pastille.
    property bool commeNiri: true
    property bool masqueVisuel: true
    onMasqueChanged: {
        commeNiri = true;
        masqueVisuel = masque;
        retourRessort.restart();
    }
    // Une fois la barre posée, la pastille retrouve son ressort (bascule, panneau)
    Timer {
        id: retourRessort
        interval: Theme.dureeOuvrir + 50
        onTriggered: fenetre.commeNiri = false
    }

    // ---- Clics (15 déc., le survol n'ouvre plus rien) : gauche = panneau, droit = barre ↔ pastille,
    // milieu (ou tap à trois doigts sur le pavé tactile) = plein écran ----
    function cliquer(bouton, nom) {
        if (bouton === Qt.RightButton)
            Etat.basculerBarre();
        else if (bouton === Qt.MiddleButton)
            Etat.pleinEcran = !Etat.pleinEcran;
        else
            Etat.basculer(nom, fenetre.sortie);
    }

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: modelData?.height ?? 0
    color: "transparent"
    // 8 px de fond d'écran entre la barre (ou la pastille) et l'anneau de focus : le compositeur ajoute ses gaps sous la zone réservée,
    // et dessine l'anneau dans ces gaps
    exclusiveZone: masque ? 0 : Math.max(0, (pastille ? Theme.ecartHaut + Theme.hauteurPastille : Theme.hauteurBarre) + Theme.ecartHaut + Config.anneau - Config.gaps)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "shell-fedora-niri-haut"
    WlrLayershell.keyboardFocus: panneauIci ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Hors panneau, seule la barre (ou la pastille, ou le bord en plein écran) reçoit la souris
    mask: Region {
        item: fenetre.panneauIci ? plein : Etat.pleinEcran ? (fenetre.cache ? bordFin : bord) : fond
    }

    FocusScope {
        id: plein
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Etat.retour()
        // Onglets de la pastille au clavier
        Keys.onLeftPressed: if (fenetre.pastilleOuverte && Etat.page === "") Etat.panneau = "notifs"
        Keys.onRightPressed: if (fenetre.pastilleOuverte && Etat.page === "") Etat.panneau = "centre"

        // Clic à côté d'un panneau : il se ferme
        MouseArea {
            anchors.fill: parent
            enabled: fenetre.panneauIci
            onClicked: Etat.fermer()
        }

        // Plein écran : bande de 4 px au bord haut (en pastille, seulement au-dessus de la pastille) ; la barre revient au survol et repart 400 ms après la sortie.
        // Deux bandes de taille fixe, échangées dans le masque : la région de saisie ne suit pas
        // toujours un changement de taille, et la barre revenue restait alors impossible à cliquer.
        // Le survol est suivi par toute la surface : le masque la limite déjà à la bande, et un parent garde
        // le survol quand la souris passe sur un bouton de la barre (une bande sœur le perdait, ou le volait aux boutons).
        HoverHandler {
            onHoveredChanged: hovered ? (sortieBord.stop(), fenetre.bordSurvole = true) : sortieBord.restart()
        }
        // En pastille, les bandes se limitent à la largeur de la pastille (19 déc.), centrées comme elle
        readonly property real largeurBord: fenetre.pastille ? fond.largeurPastille : width
        Item {
            id: bordFin
            x: Math.round((parent.width - width) / 2)
            width: parent.largeurBord
            height: 4
        }
        Item {
            id: bord
            x: Math.round((parent.width - width) / 2)
            width: parent.largeurBord
            height: fenetre.pastille ? 48 : 40
            Timer {
                id: sortieBord
                interval: 400
                onTriggered: fenetre.bordSurvole = false
            }
        }

        RectangularShadow {
            anchors.fill: fond
            visible: fenetre.pastille
            radius: fond.radius
            offset.y: fenetre.pastilleOuverte ? Theme.ombreY : 4
            blur: fenetre.pastilleOuverte ? Theme.ombreFlou : 12
            color: fenetre.pastilleOuverte ? Theme.ombre : Theme.alpha(Theme.ombre, 0.6)
            opacity: fenetre.masqueVisuel ? 0 : 1
            Behavior on opacity {
                Anim {}
            }
        }

        // Le fond qui se transforme : barre → pastille → panneau
        Rectangle {
            id: fond

            readonly property real largeurPastille: 64 + (Audio.temoin !== "" ? 21 : 0) + (AntiVeille.actif ? 22 : 0) + (fenetre.deranger ? 22 : Notifs.point ? 24 : 0)
            readonly property real largeurCible: !fenetre.pastille ? parent.width : fenetre.pastilleOuverte ? Theme.centre.largeur : fenetre.masqueVisuel ? 32 : largeurPastille
            readonly property real hauteurOnglet: Etat.panneau === "notifs" ? notifsPastille.implicitHeight : centrePastille.implicitHeight

            // Centrée ; cachée, la barre glisse au-dessus de l'écran, la pastille aussi
            x: Math.round((parent.width - width) / 2)
            y: Math.round(yAnim)
            width: Math.min(parent.width, 2 * Math.round(largeurAnim / 2))
            height: Math.round(hauteurAnim)
            radius: !fenetre.pastille ? 0 : fenetre.pastilleOuverte ? Theme.arrondi.panneau : Theme.hauteurPastille / 2
            color: !fenetre.pastille ? Theme.barre : fenetre.pastilleOuverte ? Theme.panneau : Theme.pastille
            border.width: fenetre.pastille ? 1 : 0
            border.color: Theme.panneauBordure
            clip: true

            // Les valeurs animées restent fractionnaires ; le fond, lui, est posé au pixel près
            // (largeur paire, centre fixe) : sinon ses bords et son contenu tremblent d'un demi-pixel,
            // surtout sur un écran à l'échelle 1.
            property real largeurAnim: largeurCible
            property real hauteurAnim: !fenetre.pastille ? Theme.hauteurBarre : fenetre.pastilleOuverte ? onglets.y + onglets.height + hauteurOnglet : Theme.hauteurPastille
            property real yAnim: !fenetre.pastille ? (fenetre.masqueVisuel ? -Theme.hauteurBarre - 4 : 0) : fenetre.masqueVisuel ? -44 : Theme.ecartHaut
            // Pas d'animation tant que la fenêtre prend sa taille (sinon la barre pousse de gauche à droite)
            Behavior on largeurAnim {
                enabled: fenetre.demarre
                Ressort {
                    duration: fenetre.commeNiri ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.commeNiri ? Easing.OutCubic : Easing.OutBack
                }
            }
            Behavior on yAnim {
                Ressort {
                    duration: fenetre.commeNiri ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.commeNiri ? Easing.OutCubic : Easing.OutBack
                }
            }
            Behavior on hauteurAnim {
                Ressort {
                    duration: fenetre.commeNiri ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.commeNiri ? Easing.OutCubic : Easing.OutBack
                }
            }
            Behavior on radius {
                Ressort {
                    duration: fenetre.commeNiri ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.commeNiri ? Easing.OutCubic : Easing.OutBack
                }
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
                // Fixée à l'écran pendant la transformation en pastille ; glisse avec le fond quand elle se cache
                y: -fond.y + (fenetre.pastille ? 0 : Math.min(0, fond.y))
                width: fenetre.width
                height: Theme.hauteurBarre
                opacity: fenetre.pastille ? 0 : 1
                visible: opacity > 0
                Behavior on opacity {
                    Anim {
                        ouverture: barre.opacity < 0.5
                    }
                }

                Espaces {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.espace.s
                    anchors.verticalCenter: parent.verticalCenter
                    sortie: fenetre.sortie
                }

                // Date + heure, le témoin, puis le point (ou la cloche en Ne pas déranger).
                // Clic : notifications et calendrier ; clic droit : pastille ; clic du milieu : plein écran.
                Bouton {
                    id: boutonHeure
                    anchors.centerIn: parent
                    height: 22
                    leftPadding: 10
                    rightPadding: 10
                    fond: fenetre.notifsIci ? Theme.zoneOuverte : "transparent"
                    fondSurvol: Theme.zoneSurvol
                    focusPolicy: Qt.NoFocus
                    Accessible.name: Horloge.dateCourte + " " + Horloge.heure + ". Notifications et calendrier"
                    onClicked: fenetre.cliquer(Qt.LeftButton, "notifs")
                    TapHandler {
                        acceptedButtons: Qt.RightButton | Qt.MiddleButton
                        onTapped: (point, bouton) => fenetre.cliquer(bouton, "notifs")
                    }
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
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: AntiVeille.actif
                            nom: "antiveille"
                            taille: 14
                            Accessible.name: "Anti-veille"
                        }
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: fenetre.deranger
                            nom: "deranger"
                            taille: 14
                            Accessible.name: "Ne pas déranger"
                        }
                        PointNotif {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Notifs.point && !fenetre.deranger
                        }
                    }
                }

                PiluleEtat {
                    id: pilule
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.espace.s
                    anchors.verticalCenter: parent.verticalCenter
                    ouvert: fenetre.centreIci
                    onClicked: fenetre.cliquer(Qt.LeftButton, "centre")
                }
            }

            // ---- Pastille : l'heure, le témoin, le point (ou la cloche). Reste visible en haut du panneau. ----
            MouseArea {
                id: contenuPastille
                width: Math.max(fond.largeurPastille, 64)
                height: Theme.hauteurPastille
                x: Math.round((fond.width - width) / 2)
                visible: opacity > 0
                opacity: fenetre.pastille && !fenetre.masqueVisuel ? 1 : 0
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: Horloge.heure + ". Notifications et réglages"
                // Ouverte : un clic gauche sur l'heure la referme ; fermée : onglet Notifications s'il y a des non lues
                onClicked: mouse => fenetre.cliquer(mouse.button, fenetre.pastilleOuverte ? Etat.panneau : Notifs.point ? "notifs" : "centre")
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
                        color: Theme.texte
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
                        visible: AntiVeille.actif
                        width: 22
                        height: 21
                        anchors.verticalCenter: parent.verticalCenter
                        Icone {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            nom: "antiveille"
                            taille: 14
                            couleur: Theme.texte
                        }
                    }
                    Item {
                        visible: fenetre.deranger
                        width: 22
                        height: 21
                        anchors.verticalCenter: parent.verticalCenter
                        Icone {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            nom: "deranger"
                            taille: 14
                            couleur: Theme.texte
                        }
                    }
                    Item {
                        visible: Notifs.point && !fenetre.deranger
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

            // ---- Pastille ouverte : onglets Notifications / Réglages ----
            Rectangle {
                id: onglets
                x: Theme.centre.marge
                y: 40
                width: Theme.centre.largeur - 2 * Theme.centre.marge
                height: 36
                radius: height / 2
                color: Theme.inactif
                opacity: fenetre.pastilleOuverte ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    Anim {
                        ouverture: fenetre.pastilleOuverte
                    }
                }

                Row {
                    anchors.fill: parent
                    anchors.margins: 3
                    Repeater {
                        model: [
                            { id: "notifs", nom: "Notifications", nombre: Notifs.liste.length },
                            { id: "centre", nom: "Réglages", nombre: 0 }
                        ]
                        Bouton {
                            required property var modelData
                            readonly property bool choisi: Etat.panneau === modelData.id
                            width: parent.width / 2
                            height: parent.height
                            arrondi: height / 2
                            fond: choisi ? (Theme.shellClair ? "#FFFFFF" : Theme.zoneOuverte) : "transparent"
                            Accessible.role: Accessible.PageTab
                            Accessible.name: modelData.nom
                            onClicked: Etat.panneau = modelData.id
                            contentItem: Item {
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Texte {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.nom
                                        font.weight: Theme.poidsFort
                                        color: choisi ? Theme.texte : Theme.texteSecondaire
                                    }
                                    Rectangle {
                                        visible: modelData.nombre > 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.max(18, compte.implicitWidth + 10)
                                        height: 18
                                        radius: height / 2
                                        color: Theme.accent
                                        Texte {
                                            id: compte
                                            anchors.centerIn: parent
                                            text: modelData.nombre
                                            font.pixelSize: 11
                                            color: Theme.surAccent
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Les deux onglets côte à côte ; le contenu glisse d'un onglet à l'autre
            Item {
                y: onglets.y + onglets.height
                width: Theme.centre.largeur
                height: fond.hauteurOnglet
                x: Math.round((fond.width - width) / 2)
                clip: true
                opacity: fenetre.pastilleOuverte ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    Anim {
                        ouverture: fenetre.pastilleOuverte
                    }
                }

                Row {
                    x: Etat.panneau === "centre" ? -Theme.centre.largeur : 0
                    Behavior on x {
                        Anim {}
                    }
                    PanneauNotifs {
                        id: notifsPastille
                        compact: true
                        width: Theme.centre.largeur
                        actif: fenetre.pastilleOuverte && Etat.panneau === "notifs"
                    }
                    CentreControle {
                        id: centrePastille
                        width: Theme.centre.largeur
                        actif: fenetre.pastilleOuverte && Etat.panneau === "centre"
                        ecran: fenetre.sortie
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
            anchors.topMargin: Theme.hauteurBarre + Theme.ecartHaut
            anchors.right: parent.right
            anchors.rightMargin: Theme.ecartHaut
            arrondi: Theme.centre.arrondi
            CentreControle {
                width: Theme.centre.largeur
                actif: panneauCentre.ouvert
                ecran: fenetre.sortie
            }
        }

        Panneau {
            id: panneauNotifs
            ouvert: fenetre.notifsIci && !fenetre.pastille
            origine: Item.Top
            anchors.top: parent.top
            anchors.topMargin: Theme.hauteurBarre + Theme.ecartHaut
            anchors.horizontalCenter: parent.horizontalCenter
            PanneauNotifs {
                actif: panneauNotifs.ouvert
            }
        }
    }
}
