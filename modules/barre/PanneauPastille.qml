import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants
import qs.modules.centre
import qs.modules.notifs

// Pastille ouverte (20 déc., planche « Pastille ouverte : en-tête fixe, pages verticales aimantées ») :
// - en-tête fixe : batterie | date + heure et icônes de la pastille, qui y glissent (clic : refermer) | paramètres du shell, Éteindre (menu) ;
// - dessous, une page à la fois, empilées verticalement comme le centre de contrôle de l'iPhone :
//   Notifications, Réglages, Lecture (seulement s'il y a un lecteur). La page affichée est Etat.panneau.
// Molette ou deux doigts : le contenu suit le geste, puis s'aimante sur une page avec un léger rebond
// (petit geste = 1 page, grand geste = 2) ; une liste qui peut encore défiler défile d'abord.
// Dans une sous-page des Réglages, on ne change pas de page et les points s'effacent.
Item {
    id: root

    property bool ouvert: false
    property string ecran
    signal cliquerHeure(int bouton)
    // L'heure et ses icônes viennent de la pastille (Haut.qml) : l'en-tête leur garde la place, à droite de la date
    property real largeurHeure: 0
    readonly property real decalageHeure: (dateEntete.width + ligneHeure.spacing) / 2

    readonly property real hauteurEntete: 40
    readonly property var ids: Media.actif ? ["notifs", "centre", "lecture"] : ["notifs", "centre"]
    readonly property var noms: ({ notifs: "Notifications", centre: "Réglages", lecture: "Lecture" })
    // Page affichée : suit Etat.panneau, mais garde la dernière pendant la fermeture (sinon on voit glisser vers Notifications)
    property string affichee: "centre"
    Connections {
        target: Etat
        function onPanneauChanged() {
            if (Etat.panneau !== "")
                root.affichee = Etat.panneau;
        }
    }
    readonly property int index: Math.max(0, ids.indexOf(affichee))
    readonly property Item pageActive: ({ notifs: notifs, centre: centre, lecture: lecture })[ids[index]]
    readonly property bool bloque: Etat.panneau === "centre" && Etat.page !== ""
    readonly property bool menuOuvert: menu.ouvert

    implicitWidth: Theme.centre.largeur
    implicitHeight: hauteurEntete + pageActive.implicitHeight

    function aller(i) {
        if (bloque)
            return;
        menu.ouvert = false;
        Etat.panneau = ids[Math.max(0, Math.min(ids.length - 1, i))];
    }
    // Plus de lecteur pendant qu'on est sur sa page : retour aux Réglages
    onIdsChanged: if (affichee === "lecture" && !ids.includes("lecture")) {
        affichee = "centre";
        if (Etat.panneau === "lecture")
            Etat.panneau = "centre";
    }
    // À l'ouverture, la page choisie s'affiche d'emblée, sans glisser depuis la précédente
    property bool pret: false
    onOuvertChanged: {
        menu.ouvert = false;
        pret = false;
        arriveeDate.stop();
        departDate.stop();
        if (ouvert) {
            apparitionDate = 0;
            pretTimer.restart();
            arriveeDate.start();
        } else {
            departDate.start();
        }
    }
    // La date arrive une fois l'heure en place (ressort presque posé) : elle glisse de 8 px vers la gauche en fondu
    property real apparitionDate: 0
    NumberAnimation {
        id: departDate
        target: root
        property: "apparitionDate"
        to: 0
        duration: Theme.dureeFermer
        easing.type: Easing.InCubic
    }
    SequentialAnimation {
        id: arriveeDate
        PauseAnimation {
            duration: 450
        }
        NumberAnimation {
            target: root
            property: "apparitionDate"
            to: 1
            duration: Theme.dureeOuvrir
            easing.type: Easing.OutCubic
        }
    }
    Timer {
        id: pretTimer
        interval: 50
        onTriggered: root.pret = true
    }
    // Les pages voisines ne se montrent que pendant un geste ou un glissement :
    // sinon le ressort du panneau (dépassement) ou une sous-page plus courte laissent voir la page suivante
    readonly property bool enMouvement: pages.suit || aimant.running
    function fermerMenu() {
        menu.ouvert = false;
    }

    // ---- Geste à la molette / au pavé tactile ----
    // Le contenu suit (60 % du geste ; 20 % et 48 px au plus contre une extrémité), puis 140 ms sans événement
    // terminent le geste : moins de 50 px = on reste, jusqu'à 360 px = 1 page, au-delà = 2 pages.
    property real cumul: 0
    function molette(w) {
        if (bloque)
            return;
        const d = w.pixelDelta.y !== 0 ? -w.pixelDelta.y : -w.angleDelta.y / 1.2;
        cumul += d;
        const bord = (index === 0 && cumul < 0) || (index === ids.length - 1 && cumul > 0);
        pages.suit = true;
        pages.glisse = bord ? -Math.sign(cumul) * Math.min(48, Math.abs(cumul) * 0.2) : -cumul * 0.6;
        menu.ouvert = false;
        finGeste.restart();
    }
    Timer {
        id: finGeste
        interval: 140
        onTriggered: {
            const a = root.cumul;
            const pas = Math.abs(a) >= 360 ? 2 : Math.abs(a) >= 50 ? 1 : 0;
            root.cumul = 0;
            pages.suit = false;
            pages.glisse = 0;
            root.aller(root.index + Math.sign(a) * pas);
        }
    }

    // ---- Pages ----
    Item {
        id: zone
        y: root.hauteurEntete
        width: parent.width
        height: Math.max(0, parent.height - y)
        clip: true

        // Sous les pages : ne reçoit que la molette que les pages n'ont pas prise (listes en bout de course, grille, vide)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: w => root.molette(w)
        }

        Column {
            id: pages
            property real glisse: 0
            property bool suit: false
            width: parent.width
            y: -root.pageActive.y + glisse
            // Aimantation : ~600 ms avec un léger rebond (~1,5 %)
            Behavior on y {
                enabled: !pages.suit && root.pret
                NumberAnimation {
                    id: aimant
                    duration: 600
                    easing.type: Easing.OutBack
                    easing.overshoot: 0.6
                }
            }

            PanneauNotifs {
                id: notifs
                compact: true
                width: parent.width
                actif: root.ouvert && Etat.panneau === "notifs"
                opacity: root.affichee === "notifs" || root.enMouvement ? 1 : 0
            }
            CentreControle {
                id: centre
                width: parent.width
                ligneSysteme: false
                animerHauteur: false
                margeHaut: Theme.espace.s
                actif: root.ouvert && Etat.panneau === "centre"
                ecran: root.ecran
                opacity: root.affichee === "centre" || root.enMouvement ? 1 : 0
            }
            PageLecture {
                id: lecture
                width: parent.width
                visible: !!Media.actif
                opacity: root.affichee === "lecture" || root.enMouvement ? 1 : 0
            }
        }
    }

    // Indicateur de page : points verticaux dans la marge droite ; l'actif s'étire en pilule, comme les espaces de travail
    Column {
        x: parent.width - width - 5
        y: zone.y + (zone.height - height) / 2
        spacing: 6
        z: 2
        opacity: root.bloque ? 0 : 1
        visible: opacity > 0
        Behavior on opacity {
            Anim {
                ouverture: !root.bloque
            }
        }
        Repeater {
            model: root.ids
            Item {
                id: point
                required property int index
                required property string modelData
                readonly property bool choisi: index === root.index
                width: 10
                height: choisi ? 22 : 10
                Accessible.role: Accessible.PageTab
                Accessible.name: "Page " + (index + 1) + " : " + root.noms[modelData]
                Rectangle {
                    anchors.centerIn: parent
                    width: 6
                    height: point.choisi ? 18 : 6
                    radius: width / 2
                    color: point.choisi ? Theme.texte : Theme.alpha(Theme.texte, 0.3)
                    Behavior on height {
                        Anim {}
                    }
                }
                TapHandler {
                    onTapped: root.aller(point.index)
                }
            }
        }
    }

    // ---- En-tête fixe ----
    Item {
        id: entete
        width: parent.width
        height: root.hauteurEntete
        z: 3

        // Boutons de 32 px à 4 px du haut et du bord : concentriques avec le coin (Theme.interieur(20, 4) = 16)
        Bouton {
            visible: Energie.presente
            x: (root.hauteurEntete - height) / 2
            anchors.verticalCenter: parent.verticalCenter
            height: 32
            leftPadding: Theme.espace.m
            rightPadding: Theme.espace.m
            fond: Theme.bouton
            Accessible.name: "Batterie " + Energie.pourcent + " %, mode d’alimentation"
            onClicked: {
                Etat.panneau = "centre";
                Etat.page = "energie";
            }
            contentItem: Row {
                spacing: 6
                IconeBatterie {
                    anchors.verticalCenter: parent.verticalCenter
                    niveau: Energie.niveau
                    enCharge: Energie.enCharge
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Energie.pourcent + " %"
                    font.weight: Theme.poidsFort
                }
            }
        }

        // Date + heure : clic gauche referme, droit = barre complète, milieu = plein écran
        MouseArea {
            anchors.centerIn: parent
            width: ligneHeure.width + 2 * Theme.espace.m
            height: 32
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: Horloge.dateLongue + ", " + Horloge.heure + ". Refermer"
            onClicked: mouse => root.cliquerHeure(mouse.button)
            Row {
                id: ligneHeure
                anchors.centerIn: parent
                spacing: Theme.espace.s
                Texte {
                    id: dateEntete
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: root.apparitionDate
                    transform: Translate {
                        x: 8 * (1 - root.apparitionDate)
                    }
                    text: Horloge.dateCourte
                    color: Theme.texteSecondaire
                }
                Item {
                    width: root.largeurHeure
                    height: 1
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: (root.hauteurEntete - height) / 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.espace.xs
            BoutonRond {
                implicitWidth: 32
                implicitHeight: 32
                icone: "parametres"
                Accessible.name: "Paramètres du shell"
                onClicked: Etat.ouvrirParametres("fond")
            }
            BoutonRond {
                implicitWidth: 32
                implicitHeight: 32
                icone: "eteindre"
                fond: menu.ouvert ? Theme.zoneOuverte : Theme.bouton
                Accessible.name: "Éteindre, redémarrer, verrouiller…"
                onClicked: menu.ouvert = !menu.ouvert
            }
        }
    }

    // Un clic ailleurs dans le panneau referme le menu
    MouseArea {
        anchors.fill: parent
        z: 4
        enabled: menu.ouvert
        onClicked: menu.ouvert = false
    }

    // ---- Menu d'extinction : sous le bouton, par-dessus la page ----
    Rectangle {
        id: menu
        property bool ouvert: false
        z: 5
        x: parent.width - width - 4
        y: root.hauteurEntete
        width: 220
        height: lignes.implicitHeight + 2 * 6
        radius: Theme.arrondi.bloc
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        opacity: ouvert ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            Anim {
                ouverture: menu.ouvert
            }
        }

        Column {
            id: lignes
            x: 6
            y: 6
            width: parent.width - 12
            Repeater {
                model: [
                    { nom: "Verrouiller", icone: "verrou", choisir: () => Etat.verrouiller() },
                    { nom: "Mettre en veille", icone: "veille", choisir: () => { Etat.fermer(); Quickshell.execDetached(["systemctl", "suspend"]); } },
                    { nom: "Redémarrer…", icone: "redemarrer", choisir: () => { Etat.fermer(); Etat.extinction = "redemarrer"; } },
                    { nom: "Éteindre…", icone: "eteindre", choisir: () => { Etat.fermer(); Etat.extinction = "eteindre"; } },
                    { nom: "Se déconnecter…", icone: "deconnecter", choisir: () => { Etat.fermer(); Compositeur.quitter(); } }
                ]
                LigneMenu {
                    required property var modelData
                    width: lignes.width
                    texte: modelData.nom
                    icone: modelData.icone
                    arrondi: Theme.interieur(Theme.arrondi.bloc, 6)
                    onClicked: modelData.choisir()
                }
            }
        }
    }
}
