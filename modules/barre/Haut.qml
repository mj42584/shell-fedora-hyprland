import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Le haut d'un écran : la pastille, qui s'étire en panneau (réglages rapides, notifications et calendrier, lecture).
// Une seule surface par écran, transparente hors de la pastille (masque de saisie).
PanelWindow {
    id: fenetre

    required property ShellScreen modelData
    screen: modelData
    readonly property string sortie: modelData?.name ?? ""

    readonly property bool panneauIci: Etat.panneau !== "" && Etat.ecranPanneau === sortie
    readonly property bool deranger: Notifs.nePasDeranger

    // Plein écran (Super+Z) : pastille cachée ; la souris au bord haut la fait revenir, si le réglage le permet
    property bool bordSurvole: false
    readonly property bool cache: Etat.pleinEcran && !(bordSurvole && Config.bordHaut) && !panneauIci && !refermeture
    // La pastille ouverte se referme D'ABORD, puis elle remonte (comme au verrouillage) : les deux mouvements mêlés
    // donnaient une bande qui montait en se déformant. Levé dès l'ouverture, pour être déjà là quand elle se ferme.
    property bool refermeture: false
    onPanneauIciChanged: panneauIci ? (finRefermeture.stop(), refermeture = true) : finRefermeture.restart()
    Timer {
        id: finRefermeture
        interval: Theme.ressortPose
        onTriggered: fenetre.refermeture = false
    }
    // Au démarrage de la session, la pastille descend depuis le haut, comme au retour du plein écran
    property bool demarre: false
    // Verrouillage : la pastille remonte avant ; au déverrouillage elle est déjà en place, sous celle du verrouillage
    readonly property bool masqueVerrou: Etat.voileVerrou && !Etat.retourVerrou
    readonly property bool masque: cache || !demarre || masqueVerrou
    Timer {
        running: true
        interval: 300
        onTriggered: fenetre.demarre = true
    }
    // En plein écran, la pastille part et revient au rythme des fenêtres : 250 ms OutCubic, sans dépassement.
    // Ouverte ou élargie, elle garde son ressort.
    // Le visuel suit `masque` par une copie posée APRÈS le choix de l'animation : sinon les Behavior
    // peuvent démarrer avant le changement de rythmeFenetres et garder le ressort lent de la pastille.
    property bool rythmeFenetres: true
    property bool masqueVisuel: true
    onMasqueChanged: {
        // Ouverte alors qu'elle était cachée (IPC) : le ressort, comme sa largeur et sa hauteur
        rythmeFenetres = !panneauIci;
        masqueVisuel = masque;
        retourRessort.restart();
    }
    // Une fois posée, la pastille retrouve son ressort
    Timer {
        id: retourRessort
        interval: Theme.dureeOuvrir + 50
        onTriggered: fenetre.rythmeFenetres = false
    }

    // ---- Survol : ouvre après un délai ; ouvert au survol, se referme 300 ms après la sortie ----
    readonly property bool survole: !masqueVisuel && survolFond.hovered
    readonly property bool peutOuvrir: survole && !survolBloque && Config.survol
    onPeutOuvrirChanged: peutOuvrir ? ouvrirAuSurvol.restart() : ouvrirAuSurvol.stop()

    // Après une bascule en plein écran, rien ne s'ouvre tant que la souris n'est pas sortie de la pastille
    // (on attend la fin du ressort, pendant lequel la pastille change de forme sous la souris)
    property bool survolBloque: false
    Timer {
        interval: 100
        repeat: true
        running: fenetre.survolBloque
        property real debut: 0
        onRunningChanged: debut = Date.now()
        onTriggered: if (!fenetre.survole && Date.now() - debut > 800) fenetre.survolBloque = false
    }

    Timer {
        id: ouvrirAuSurvol
        interval: Config.delaiSurvol
        onTriggered: if (!fenetre.panneauIci && (Etat.panneau === "" || Etat.parSurvol)) Etat.ouvrir(Etat.pageAuto(), fenetre.sortie, true)
    }
    Timer {
        interval: 300
        running: fenetre.panneauIci && Etat.parSurvol && !fenetre.survole
        onTriggered: Etat.fermer()
    }

    // ---- Clics : gauche = panneau (ouvert au survol, un clic le garde ouvert),
    // droit ou milieu (tap à trois doigts sur le pavé tactile) = plein écran, et retour ----
    function cliquer(bouton, nom) {
        if (bouton === Qt.LeftButton) {
            if (Config.clic)
                Etat.basculer(nom, fenetre.sortie);
        } else {
            survolBloque = true;
            Etat.fermer();
            Etat.basculerPleinEcran();
        }
    }

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: modelData?.height ?? 0
    color: "transparent"
    // 8 px de fond d'écran entre la pastille et l'anneau de focus : le compositeur ajoute ses gaps sous la zone réservée,
    // et dessine l'anneau dans ces gaps
    // (pendant le verrouillage, la place reste réservée : les fenêtres ne bougent pas sous le voile)
    exclusiveZone: cache || !demarre ? 0 : Math.max(0, 2 * Theme.ecartHaut + Theme.hauteurPastille + Config.anneau - Config.gaps)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "shell-fedora-hyprland-haut"
    // Ouvert au survol, le panneau ne prend pas le clavier à la fenêtre (il le prend au premier clic)
    WlrLayershell.keyboardFocus: !panneauIci ? WlrKeyboardFocus.None : Etat.parSurvol ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive

    // Hors panneau, seule la pastille (ou le bord en plein écran) reçoit la souris
    mask: Region {
        item: fenetre.panneauIci ? plein : Etat.pleinEcran ? (!fenetre.cache ? bord : Config.bordHaut ? bordFin : rien) : fond
    }

    FocusScope {
        id: plein
        anchors.fill: parent
        focus: true

        // Verrouillage : le fond d'écran recouvre les fenêtres en fondu (sous la pastille, qui remonte), puis l'écran
        // verrouillé, identique, prend la place ; au retour, ce voile s'efface et les fenêtres réapparaissent.
        // Décodé dès le démarrage, en arrière-plan : au clic sur Verrouiller, il n'y a plus qu'à le montrer (le décoder
        // à ce moment-là bloquait les premières images de l'animation). Hors de la région de saisie : il ne prend pas la souris.
        Image {
            anchors.fill: parent
            source: Theme.copieFond(fenetre.sortie) || Theme.source(Theme.fondEcran)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(width * (fenetre.screen?.devicePixelRatio ?? 1), height * (fenetre.screen?.devicePixelRatio ?? 1))
            onStatusChanged: if (status === Image.Error && source.toString() !== Theme.source(Theme.fondEcran)) source = Theme.source(Theme.fondEcran)
            visible: opacity > 0
            opacity: Etat.voileVerrou ? 1 : 0
            Fondu on opacity {}
        }
        Keys.onEscapePressed: panneauPastille.menuOuvert ? panneauPastille.fermerMenu() : Etat.retour()
        // Pages de la pastille au clavier (pas dans une sous-page des Réglages)
        Keys.onUpPressed: if (fenetre.panneauIci) panneauPastille.aller(panneauPastille.index - 1)
        Keys.onDownPressed: if (fenetre.panneauIci) panneauPastille.aller(panneauPastille.index + 1)
        Keys.onPressed: event => {
            if (fenetre.panneauIci && (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown)) {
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

        // Plein écran : bande de 4 px au bord haut, au-dessus de la pastille ; elle revient au survol et repart 400 ms après la sortie.
        // Deux bandes de taille fixe, échangées dans le masque : la région de saisie ne suit pas
        // toujours un changement de taille, et la pastille revenue restait alors impossible à cliquer.
        // Le survol est suivi par toute la surface : le masque la limite déjà à la bande, et un parent garde
        // le survol quand la souris passe sur un bouton (une bande sœur le perdait, ou le volait aux boutons).
        // La position compte aussi : panneau ouvert, toute la surface est survolée, et le compositeur ne signale pas
        // la sortie quand le masque rétrécit sous une souris immobile (Super+Z restait alors sans effet).
        HoverHandler {
            id: survolSurface
            readonly property bool surBord: hovered && bord.contains(bord.mapFromItem(plein, point.position))
            onSurBordChanged: surBord ? (sortieBord.stop(), fenetre.bordSurvole = true) : sortieBord.restart()
        }
        Item {
            id: rien
        }
        Item {
            id: bordFin
            x: Math.round((parent.width - width) / 2)
            width: fond.largeurPastille
            height: 4
        }
        Item {
            id: bord
            x: Math.round((parent.width - width) / 2)
            width: fond.largeurPastille
            height: 48
            Timer {
                id: sortieBord
                interval: 400
                onTriggered: fenetre.bordSurvole = false
            }
        }

        RectangularShadow {
            anchors.fill: fond
            radius: fond.radius
            // L'ombre grandit avec la boîte : 0 = pastille, 1 = panneau
            property real ampleur: fenetre.panneauIci ? 1 : 0
            Behavior on ampleur {
                Ressort {}
            }
            offset.y: 4 + (Theme.ombreY - 4) * ampleur
            blur: 12 + (Theme.ombreFlou - 12) * ampleur
            color: Theme.alpha(Theme.ombre, 0.6 + 0.4 * ampleur)
            opacity: fenetre.masqueVisuel ? 0 : 1
            Fondu on opacity {}
        }

        // La boîte qui se transforme : pastille → panneau
        Rectangle {
            id: fond

            readonly property real largeurPastille: 64 + (Audio.temoin !== "" ? 21 : 0) + (AntiVeille.actif ? 22 : 0) + (fenetre.deranger ? 22 : Notifs.point ? 24 : 0)
            readonly property real largeurCible: fenetre.panneauIci ? Theme.centre.largeur : largeurPastille

            // Centrée ; cachée, elle glisse au-dessus de l'écran
            x: Math.round((parent.width - width) / 2)

            // Survol de la pastille (et de la pastille ouverte, qui est la même boîte)
            HoverHandler {
                id: survolFond
            }
            y: Math.round(yAnim)
            width: Math.min(parent.width, 2 * Math.round(largeurAnim / 2))
            height: Math.round(hauteurAnim)
            radius: fenetre.panneauIci ? Theme.arrondi.panneau : Theme.hauteurPastille / 2
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            clip: true

            // Les valeurs animées restent fractionnaires ; le fond, lui, est posé au pixel près
            // (largeur paire, centre fixe) : sinon ses bords et son contenu tremblent d'un demi-pixel,
            // surtout sur un écran à l'échelle 1.
            property real largeurAnim: largeurCible
            property real hauteurAnim: fenetre.panneauIci ? panneauPastille.implicitHeight : Theme.hauteurPastille
            // Ouverte, la pastille grandit aussi vers le haut (4 px) : la ligne de l'en-tête reste celle de la pastille,
            // et l'heure ne glisse qu'à l'horizontale (decalY compense exactement, au même ressort)
            property real yAnim: fenetre.masqueVisuel ? -44 : fenetre.panneauIci ? Theme.ecartHaut - (panneauPastille.hauteurEntete - Theme.hauteurPastille) / 2 : Theme.ecartHaut
            // Pas d'animation tant que la fenêtre prend sa taille (sinon elle pousse de gauche à droite)
            Behavior on largeurAnim {
                enabled: fenetre.demarre
                Ressort {
                    rebond: !fenetre.rythmeFenetres
                }
            }
            Behavior on yAnim {
                Ressort {
                    rebond: !fenetre.rythmeFenetres
                }
            }
            Behavior on hauteurAnim {
                Ressort {
                    rebond: !fenetre.rythmeFenetres
                }
            }
            Behavior on radius {
                Ressort {
                    rebond: !fenetre.rythmeFenetres
                }
            }
            Behavior on color {
                AnimCouleur {}
            }

            // Un clic dans un vide du panneau (ou avant que l'en-tête apparaisse) ne passe pas au « clic à côté », qui fermerait ;
            // ouvert au survol, il le garde ouvert (sauf clic gauche désactivé)
            MouseArea {
                anchors.fill: parent
                enabled: fenetre.panneauIci
                onClicked: if (Config.clic) Etat.parSurvol = false
            }

            // ---- L'heure, le témoin, la tasse, le point (ou la cloche) ----
            // Ils restent affichés à l'ouverture : ils glissent au rythme du ressort jusqu'à leur place dans l'en-tête,
            // à droite de la date (qui, elle, apparaît en fondu avec le panneau).
            MouseArea {
                id: contenuPastille
                property real decalX: fenetre.panneauIci ? panneauPastille.decalageHeure : 0
                property real decalY: fenetre.panneauIci ? (panneauPastille.hauteurEntete - Theme.hauteurPastille) / 2 : 0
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
                enabled: !fenetre.panneauIci
                visible: opacity > 0
                opacity: !fenetre.masqueVisuel ? 1 : 0
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: Langue.tr("%1. Notifications et réglages", Horloge.heure)
                // La page d'ouverture dépend de la situation (Etat.pageAuto : urgence, nouvelles, lecture, 30 s)
                onClicked: mouse => fenetre.cliquer(mouse.button, Etat.pageAuto())
                Fondu on opacity {}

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
                ouvert: fenetre.panneauIci
                ecran: fenetre.sortie
                largeurHeure: rangeeHeure.width
                // Un clic gauche sur l'heure de l'en-tête referme, même ouverte au survol (sauf clic gauche désactivé)
                onCliquerHeure: bouton => {
                    if (bouton !== Qt.LeftButton)
                        fenetre.cliquer(bouton, Etat.panneau);
                    else if (Config.clic)
                        Etat.fermer();
                }
                opacity: fenetre.panneauIci ? 1 : 0
                visible: opacity > 0
                // Ouverture : la pastille s'étire d'abord, le contenu apparaît 250 ms après (fermeture : tout de suite)
                Fondu on opacity {
                    retard: Theme.dureeOuvrir
                }
            }
        }
    }
}
