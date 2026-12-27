import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Dock (19 déc., comme celui de GNOME ; planches « Dock » de la maquette), un par écran.
// En bas au centre, 8 px du bord. Masqué : la souris au bord bas le fait monter, il repart 400 ms après la sortie ;
// ou toujours visible (paramètres, voir PlaceDock). Toujours visible aussi sur un espace de travail sans fenêtre, sauf en plein écran.
// Épinglées | ouvertes non épinglées | Afficher les applications. Clic droit : fenêtres, actions, épingler, quitter.
PanelWindow {
    id: fenetre

    required property var modelData
    screen: modelData

    readonly property int hauteur: case_ + 16
    readonly property int marge: 8
    readonly property int case_: Config.dockTaille + 12

    // Id de l'appli dont le menu est ouvert
    property string menu: ""
    property bool survole: false
    // Visible aussi s'il l'est toujours, et tant que l'espace de travail affiché n'a aucune fenêtre (sauf en plein écran)
    readonly property bool montre: survole || menu !== "" || (!Etat.pleinEcran && (Config.dockMasque === "toujours" || Compositeur.espaceVide(modelData.name)))

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "shell-fedora-hyprland-dock"
    WlrLayershell.keyboardFocus: menu !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Menu ouvert : toute la surface (un clic à côté le ferme) ; sinon le dock montré, ou la bande du bord bas
    mask: Region {
        item: fenetre.menu !== "" ? plein : fenetre.montre ? zone : bordFin
    }

    FocusScope {
        id: plein
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: fenetre.menu = ""

        MouseArea {
            anchors.fill: parent
            enabled: fenetre.menu !== ""
            acceptedButtons: Qt.AllButtons
            onClicked: fenetre.menu = ""
        }

        // Survol suivi par toute la surface, que le masque limite déjà à la bande ou au dock (comme la pastille en plein écran)
        HoverHandler {
            onHoveredChanged: hovered ? (sortie.stop(), fenetre.survole = true) : sortie.restart()
        }
        Timer {
            id: sortie
            interval: 400
            onTriggered: fenetre.survole = false
        }

        // Bande de 4 px au bord bas, de la largeur du dock
        Item {
            id: bordFin
            x: boite.x
            width: boite.width
            y: parent.height - 4
            height: 4
        }
        // Le dock et l'écart de 8 px sous lui : la souris qui monte du bord ne le perd pas
        Item {
            id: zone
            x: boite.x
            width: boite.width
            y: parent.height - fenetre.hauteur - fenetre.marge
            height: fenetre.hauteur + fenetre.marge
        }

        Item {
            id: dock
            anchors.fill: parent
            // Part et revient en 250 ms sans rebond, comme la pastille
            property real decalage: fenetre.montre ? 0 : fenetre.hauteur + fenetre.marge + 4
            Behavior on decalage {
                Ressort {
                    rebond: false
                }
            }
            opacity: fenetre.montre ? 1 : 0
            Behavior on opacity {
                Ressort {
                    rebond: false
                }
            }
            visible: opacity > 0

            RectangularShadow {
                anchors.fill: boite
                radius: boite.radius
                offset.y: Theme.ombreY
                blur: Theme.ombreFlou
                color: Theme.ombre
            }

            Rectangle {
                id: boite
                x: Math.round((parent.width - width) / 2)
                y: parent.height - fenetre.marge - fenetre.hauteur + dock.decalage
                width: rangee.width + 16
                height: fenetre.hauteur
                radius: Theme.arrondi.panneau
                color: Theme.panneau
                border.width: 1
                border.color: Theme.panneauBordure

                Row {
                    id: rangee
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: Dock.applis
                        delegate: Row {
                            id: element
                            required property var modelData
                            required property int index
                            readonly property var a: modelData
                            spacing: 4
                            // Trait entre les épinglées et les autres
                            Separateur {
                                visible: !element.a.epingle && element.index > 0 && Dock.applis[element.index - 1].epingle
                            }
                            Case {
                                surface: fenetre
                                appli: element.a
                            }
                        }
                    }

                    Separateur {}

                    // Afficher les applications : la grille du lanceur
                    MouseArea {
                        id: boutonApplis
                        width: fenetre.case_
                        height: fenetre.case_
                        hoverEnabled: true
                        onClicked: {
                            Etat.fermer();
                            Etat.lanceurOuvert = true;
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.interieur(Theme.arrondi.panneau, 8)
                            color: boutonApplis.containsMouse ? Theme.zoneSurvol : "transparent"
                            Behavior on color {
                                AnimCouleur {}
                            }
                        }
                        Icone {
                            anchors.centerIn: parent
                            nom: "view-app-grid"
                            taille: Math.round(Config.dockTaille * 2 / 3)
                        }
                        Bulle {
                            montre: boutonApplis.containsMouse
                            texte: Langue.tr("Afficher les applications")
                        }
                    }
                }
            }
        }
    }

    component Separateur: Rectangle {
        anchors.verticalCenter: parent?.verticalCenter
        width: 9
        height: 32
        color: "transparent"
        Rectangle {
            anchors.centerIn: parent
            width: 1
            height: parent.height
            color: Theme.separateur
        }
    }

    // Infobulle au-dessus d'une case, 8 px au-dessus du dock
    component Bulle: Rectangle {
        property string texte
        property bool montre: false
        opacity: montre ? 1 : 0
        visible: opacity > 0
        Fondu on opacity {
            retard: Theme.delaiInfobulle
        }
        x: Math.round((parent.width - width) / 2)
        y: -16 - height
        width: etiquette.implicitWidth + 24
        height: 28
        radius: height / 2
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        Texte {
            id: etiquette
            anchors.centerIn: parent
            text: parent.texte
        }
    }

    component Case: MouseArea {
        id: kase
        required property var surface
        required property var appli
        readonly property int n: appli.fenetres.length
        readonly property bool menuOuvert: kase.surface.menu === appli.id
        // Pulsation entre le clic et l'ouverture de la fenêtre (10 s au plus)
        property bool lancement: false
        onNChanged: if (n > 0) lancement = false

        width: surface.case_
        height: surface.case_
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: souris => {
            if (souris.button === Qt.RightButton) {
                kase.surface.menu = menuOuvert ? "" : appli.id;
                return;
            }
            kase.surface.menu = "";
            // Clic du milieu : nouvelle fenêtre (comme GNOME)
            if (souris.button === Qt.MiddleButton || n === 0) {
                kase.lancer();
                return;
            }
            Dock.activer(appli);
        }
        function lancer() {
            lancement = true;
            finLancement.restart();
            Dock.lancer(appli.entree);
        }
        Timer {
            id: finLancement
            interval: 10000
            onTriggered: kase.lancement = false
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.interieur(Theme.arrondi.panneau, 8)
            color: kase.menuOuvert ? Theme.zoneOuverte : kase.containsMouse ? Theme.zoneSurvol : "transparent"
            Behavior on color {
                AnimCouleur {}
            }
        }

        IconImage {
            id: icone
            anchors.horizontalCenter: parent.horizontalCenter
            y: 4
            implicitSize: Config.dockTaille
            source: Icones.chemin(kase.appli.entree?.icon || kase.appli.id, "application-x-executable")
            asynchronous: true
            Pulsation on opacity {
                running: kase.lancement
                onRunningChanged: if (!running) icone.opacity = 1
            }
        }

        // Points des fenêtres ouvertes (3 au plus) ; appli active = pilule accent
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            spacing: 3
            Repeater {
                model: !Config.dockPoints ? 0 : kase.appli.active ? 1 : Math.min(kase.n, 3)
                Rectangle {
                    width: kase.appli.active ? 14 : 4
                    height: 4
                    radius: 2
                    color: kase.appli.active ? Theme.accent : Theme.texteSecondaire
                }
            }
        }

        Bulle {
            montre: kase.containsMouse && !kase.menuOuvert
            texte: kase.appli.entree?.name ?? kase.appli.id
        }

        // Menu du clic droit
        Panneau {
            id: menuPanneau
            ouvert: kase.menuOuvert
            origine: Item.Bottom
            arrondi: Theme.arrondi.bloc
            x: Math.round((kase.width - width) / 2)
            y: -16 - height

            Column {
                width: 280
                padding: 4

                Repeater {
                    model: kase.menuOuvert ? kase.lignes() : []
                    delegate: Item {
                        id: ligne
                        required property var modelData
                        width: 272
                        height: modelData.sep ? 9 : 36
                        Rectangle {
                            visible: ligne.modelData.sep === true
                            anchors.centerIn: parent
                            width: parent.width - 16
                            height: 1
                            color: Theme.separateur
                        }
                        MouseArea {
                            id: zoneLigne
                            visible: !ligne.modelData.sep
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                kase.surface.menu = "";
                                ligne.modelData.faire();
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.interieur(Theme.arrondi.bloc, 4)
                                color: zoneLigne.containsMouse ? Theme.zoneSurvol : "transparent"
                                Behavior on color {
                                    AnimCouleur {}
                                }
                            }
                            Rectangle {
                                id: point
                                visible: ligne.modelData.fenetre !== undefined
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: ligne.modelData.fenetre?.activated ? Theme.accent : Theme.texteSecondaire
                            }
                            Texte {
                                x: point.visible ? 26 : 12
                                width: parent.width - x - 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: ligne.modelData.texte ?? ""
                            }
                        }
                    }
                }
            }
        }

        function lignes() {
            const a = appli, r = [];
            for (const t of a.fenetres)
                r.push({ fenetre: t, texte: t.title || (a.entree?.name ?? a.id), faire: () => Compositeur.activer(t) });
            if (r.length)
                r.push({ sep: true });
            for (const act of a.entree?.actions ?? [])
                r.push({ texte: act.name, faire: () => act.execute() });
            if (!(a.entree?.actions ?? []).length && a.entree)
                r.push({ texte: n ? Langue.tr("Nouvelle fenêtre") : Langue.tr("Ouvrir"), faire: () => kase.lancer() });
            r.push({ sep: true });
            if (a.entree)
                r.push({ texte: a.epingle ? Langue.tr("Retirer du dock") : Langue.tr("Épingler au dock"), faire: () => Dock.basculerEpingle(a.id) });
            if (DesktopEntries.byId("org.gnome.Software"))
                r.push({ texte: Langue.tr("Infos de l’application"), faire: () => Dock.infos(a) });
            if (n) {
                r.push({ sep: true });
                r.push({ texte: n > 1 ? Langue.tr("Quitter (%1 fenêtres)", n) : Langue.tr("Quitter"), faire: () => Dock.quitter(a) });
            }
            return r;
        }
    }
}
