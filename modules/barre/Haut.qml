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
    // En mode pastille, la pastille elle-même devient le panneau (pages Notifications / Réglages / Lecture)
    readonly property bool pastilleOuverte: pastille && panneauIci
    readonly property bool deranger: Notifs.nePasDeranger

    // Plein écran (Super+Z) : barre et pastille cachées ; la souris au bord haut les fait revenir
    property bool bordSurvole: false
    readonly property bool cache: Etat.pleinEcran && !bordSurvole && !panneauIci
    // Au démarrage de la session, la barre (ou la pastille) descend depuis le haut, comme au retour du plein écran
    property bool demarre: false
    // Verrouillage : la barre remonte avant, et redescend au retour ; en pastille, la pastille est déjà en place
    // au déverrouillage (sous celle du verrouillage), elle ne redescend pas.
    readonly property bool masqueVerrou: Etat.voileVerrou && !(pastille && Etat.retourVerrou)
    readonly property bool masque: cache || !demarre || masqueVerrou
    Timer {
        running: true
        interval: 300
        onTriggered: fenetre.demarre = true
    }
    // En plein écran, la barre part et revient au rythme des fenêtres : 250 ms OutCubic, sans dépassement.
    // La pastille et son panneau gardent leur ressort à dépassement.
    // Le visuel suit `masque` par une copie posée APRÈS le choix de l'animation : sinon les Behavior
    // peuvent démarrer avant le changement de rythmeFenetres et garder le ressort lent de la pastille.
    property bool rythmeFenetres: true
    property bool masqueVisuel: true
    onMasqueChanged: {
        rythmeFenetres = true;
        masqueVisuel = masque;
        retourRessort.restart();
    }
    // Une fois la barre posée, la pastille retrouve son ressort (bascule, panneau)
    Timer {
        id: retourRessort
        interval: Theme.dureeOuvrir + 50
        onTriggered: fenetre.rythmeFenetres = false
    }

    // ---- Survol (20 déc., de retour) : ouvre après 400 ms ; ouvert au survol, se referme 300 ms après la sortie ----
    readonly property string zoneSous: masqueVisuel ? "" : pastille ? (survolFond.hovered ? "pastille" : "") : boutonHeure.hovered ? "notifs" : pilule.hovered ? "centre" : ""
    readonly property string zoneSurvolee: survolBloque ? "" : zoneSous
    readonly property bool survole: zoneSurvolee !== "" || (pastille ? survolFond.hovered : survolCentre.hovered || survolNotifs.hovered)
    onZoneSurvoleeChanged: zoneSurvolee !== "" ? ouvrirAuSurvol.restart() : ouvrirAuSurvol.stop()

    // Après une bascule barre ↔ pastille, rien ne se rouvre tant que la souris n'est pas sortie de la zone
    // (on attend la fin du ressort, pendant lequel la zone change de forme sous la souris)
    property bool survolBloque: false
    Timer {
        interval: 100
        repeat: true
        running: fenetre.survolBloque
        property real debut: 0
        onRunningChanged: debut = Date.now()
        onTriggered: if (fenetre.zoneSous === "" && Date.now() - debut > 800) fenetre.survolBloque = false
    }

    Timer {
        id: ouvrirAuSurvol
        interval: 400
        onTriggered: {
            const z = fenetre.zoneSurvolee;
            if (z === "" || (Etat.panneau !== "" && !Etat.parSurvol))
                return;
            if (z === "pastille") {
                if (!fenetre.panneauIci)
                    Etat.ouvrir(Etat.pageAuto(), fenetre.sortie, true);
            } else if (!(fenetre.panneauIci && Etat.panneau === z)) {
                Etat.ouvrir(z, fenetre.sortie, true);
            }
        }
    }
    Timer {
        interval: 300
        running: fenetre.panneauIci && Etat.parSurvol && !fenetre.survole
        onTriggered: Etat.fermer()
    }

    // ---- Clics : gauche = panneau (ouvert au survol, un clic le garde ouvert), droit = barre ↔ pastille,
    // milieu (ou tap à trois doigts sur le pavé tactile) = plein écran ----
    function cliquer(bouton, nom) {
        if (bouton === Qt.RightButton) {
            ouvrirAuSurvol.stop();
            survolBloque = true;
            Etat.basculerBarre();
        } else if (bouton === Qt.MiddleButton)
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
    // (pendant le verrouillage, la place reste réservée : les fenêtres ne bougent pas sous le voile)
    exclusiveZone: cache || !demarre ? 0 : Math.max(0, (pastille ? Theme.ecartHaut + Theme.hauteurPastille : Theme.hauteurBarre) + Theme.ecartHaut + Config.anneau - Config.gaps)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "shell-fedora-niri-haut"
    // Ouvert au survol, le panneau ne prend pas le clavier à la fenêtre (il le prend au premier clic)
    WlrLayershell.keyboardFocus: !panneauIci ? WlrKeyboardFocus.None : Etat.parSurvol ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive

    // Hors panneau, seule la barre (ou la pastille, ou le bord en plein écran) reçoit la souris
    mask: Region {
        item: fenetre.panneauIci ? plein : Etat.pleinEcran ? (fenetre.cache ? bordFin : bord) : fond
    }

    FocusScope {
        id: plein
        anchors.fill: parent
        focus: true

        // Verrouillage : le fond d'écran recouvre les fenêtres en fondu (sous la barre, qui remonte), puis l'écran
        // verrouillé, identique, prend la place ; au retour, ce voile s'efface et les fenêtres réapparaissent.
        // Hors de la région de saisie : il ne prend pas la souris.
        Loader {
            anchors.fill: parent
            active: Etat.voileVerrou || (item?.opacity ?? 0) > 0
            sourceComponent: Image {
                // Chargé d'un coup (copie à la taille de l'écran) : le fondu part d'une image prête
                source: Theme.copieFond(fenetre.sortie) || Theme.source(Theme.fondEcran)
                asynchronous: false
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(width * (fenetre.screen?.devicePixelRatio ?? 1), height * (fenetre.screen?.devicePixelRatio ?? 1))
                onStatusChanged: if (status === Image.Error && source.toString() !== Theme.source(Theme.fondEcran)) source = Theme.source(Theme.fondEcran)
                opacity: 0
                // L'opacité part de 0 à la création, puis suit le voile (le Behavior anime ce premier changement)
                Component.onCompleted: opacity = Qt.binding(() => Etat.voileVerrou ? 1 : 0)
                Behavior on opacity {
                    Anim {
                        ouverture: Etat.voileVerrou
                    }
                }
            }
        }
        Keys.onEscapePressed: panneauPastille.menuOuvert ? panneauPastille.fermerMenu() : Etat.retour()
        // Pages de la pastille au clavier (pas dans une sous-page des Réglages)
        Keys.onUpPressed: if (fenetre.pastilleOuverte) panneauPastille.aller(panneauPastille.index - 1)
        Keys.onDownPressed: if (fenetre.pastilleOuverte) panneauPastille.aller(panneauPastille.index + 1)
        Keys.onPressed: event => {
            if (fenetre.pastilleOuverte && (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown)) {
                panneauPastille.aller(panneauPastille.index + (event.key === Qt.Key_PageDown ? 1 : -1));
                event.accepted = true;
            }
        }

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

            // Centrée ; cachée, la barre glisse au-dessus de l'écran, la pastille aussi
            x: Math.round((parent.width - width) / 2)

            // Survol de la pastille (et de la pastille ouverte, qui est la même boîte)
            HoverHandler {
                id: survolFond
            }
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
            property real hauteurAnim: !fenetre.pastille ? Theme.hauteurBarre : fenetre.pastilleOuverte ? panneauPastille.implicitHeight : Theme.hauteurPastille
            // Ouverte, la pastille grandit aussi vers le haut (4 px) : la ligne de l'en-tête reste celle de la pastille,
            // et l'heure ne glisse qu'à l'horizontale (decalY compense exactement, au même ressort)
            property real yAnim: !fenetre.pastille ? (fenetre.masqueVisuel ? -Theme.hauteurBarre - 4 : 0) : fenetre.masqueVisuel ? -44 : fenetre.pastilleOuverte ? Theme.ecartHaut - (panneauPastille.hauteurEntete - Theme.hauteurPastille) / 2 : Theme.ecartHaut
            // Pas d'animation tant que la fenêtre prend sa taille (sinon la barre pousse de gauche à droite)
            Behavior on largeurAnim {
                enabled: fenetre.demarre
                Ressort {
                    duration: fenetre.rythmeFenetres ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.rythmeFenetres ? Easing.OutCubic : Easing.OutBack
                }
            }
            Behavior on yAnim {
                Ressort {
                    duration: fenetre.rythmeFenetres ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.rythmeFenetres ? Easing.OutCubic : Easing.OutBack
                }
            }
            Behavior on hauteurAnim {
                Ressort {
                    duration: fenetre.rythmeFenetres ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.rythmeFenetres ? Easing.OutCubic : Easing.OutBack
                }
            }
            Behavior on radius {
                Ressort {
                    duration: fenetre.rythmeFenetres ? Theme.dureeOuvrir : 700
                    easing.type: fenetre.rythmeFenetres ? Easing.OutCubic : Easing.OutBack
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

            // ---- L'heure, le témoin, la tasse, le point (ou la cloche) ----
            // Ils restent affichés à l'ouverture : ils glissent au rythme du ressort jusqu'à leur place dans l'en-tête,
            // à droite de la date (qui, elle, apparaît en fondu avec le panneau).
            MouseArea {
                id: contenuPastille
                property real decalX: fenetre.pastilleOuverte ? panneauPastille.decalageHeure : 0
                property real decalY: fenetre.pastilleOuverte ? (panneauPastille.hauteurEntete - Theme.hauteurPastille) / 2 : 0
                Behavior on decalX {
                    Ressort {}
                }
                Behavior on decalY {
                    Ressort {}
                }
                width: Math.max(fond.largeurPastille, 64)
                height: Theme.hauteurPastille
                x: Math.round((fond.width - width) / 2 + decalX)
                y: Math.round(decalY)
                z: 1
                // Ouverte, les clics passent à l'en-tête du panneau
                enabled: !fenetre.pastilleOuverte
                visible: opacity > 0
                opacity: fenetre.pastille && !fenetre.masqueVisuel ? 1 : 0
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: Horloge.heure + ". Notifications et réglages"
                // La page d'ouverture dépend de la situation (Etat.pageAuto : urgence, nouvelles, lecture, 30 s)
                onClicked: mouse => fenetre.cliquer(mouse.button, Etat.pageAuto())
                Behavior on opacity {
                    Anim {
                        ouverture: contenuPastille.opacity < 0.5
                    }
                }

                Row {
                    id: rangeeHeure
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

            // ---- Pastille ouverte : en-tête fixe et pages verticales (20 déc.) ----
            PanneauPastille {
                id: panneauPastille
                x: Math.round((fond.width - width) / 2)
                width: Theme.centre.largeur
                height: fond.height
                ouvert: fenetre.pastilleOuverte
                ecran: fenetre.sortie
                largeurHeure: rangeeHeure.width
                // Un clic gauche sur l'heure de l'en-tête referme, même ouverte au survol
                onCliquerHeure: bouton => bouton === Qt.LeftButton ? Etat.fermer() : fenetre.cliquer(bouton, Etat.panneau)
                opacity: fenetre.pastilleOuverte ? 1 : 0
                visible: opacity > 0
                // Ouverture : la pastille s'étire d'abord, le contenu apparaît 250 ms après (fermeture : tout de suite)
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: fenetre.pastilleOuverte ? 250 : 0
                        }
                        Anim {
                            ouverture: fenetre.pastilleOuverte
                        }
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
            HoverHandler {
                id: survolCentre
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
            HoverHandler {
                id: survolNotifs
            }
        }
    }
}
