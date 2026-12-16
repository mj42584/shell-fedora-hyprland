import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Outil de capture d'écran (comme GNOME) : barre en pilule en bas au centre de l'écran actif.
// Zone / Écran / Fenêtre, pointeur, bouton de capture. Ouvert par Impr. écran ou le bouton du centre de contrôle.
// Niri fait la capture : Zone ouvre sa sélection, Écran et Fenêtre (la fenêtre active) capturent tout de suite ;
// l'image va dans le presse-papiers et dans le dossier `screenshot-path` de Niri.
PanelWindow {
    id: fenetre

    readonly property bool ouvert: Etat.captureOuverte
    readonly property var modes: [
        { id: "zone", icone: "edit-select-all", titre: "Zone" },
        { id: "ecran", icone: "video-display", titre: "Écran" },
        { id: "fenetre", icone: "focus-windows", titre: "Fenêtre" }
    ]
    property int mode: 0
    property bool pointeur: false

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
    WlrLayershell.namespace: "shell-fedora-niri-capture"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOuvertChanged: if (ouvert) clavier.forceActiveFocus()

    IpcHandler {
        target: "capture"
        function ouvrir(): void {
            Etat.fermer();
            Etat.lanceurOuvert = false;
            Etat.captureOuverte = true;
        }
    }

    function fermer() {
        Etat.captureOuverte = false;
    }

    function capturer() {
        fermer();
        declencher.restart();
    }

    // La barre doit avoir disparu avant que Niri capture l'écran
    Timer {
        id: declencher
        interval: Theme.dureeFermer + 50
        onTriggered: {
            const m = fenetre.modes[fenetre.mode].id;
            if (m === "zone")
                Niri.action("Screenshot", { show_pointer: fenetre.pointeur });
            else if (m === "ecran")
                Niri.action("ScreenshotScreen", { write_to_disk: true, show_pointer: fenetre.pointeur });
            else
                Niri.action("ScreenshotWindow", { write_to_disk: true });   // Niri 25.08 : pas de pointeur pour une fenêtre
        }
    }

    // Clic à côté : referme
    MouseArea {
        anchors.fill: parent
        onClicked: fenetre.fermer()
    }

    // Clavier (comme GNOME) : ← / → pour le mode, P pour le pointeur, Entrée ou Espace pour capturer, Échap pour fermer
    Item {
        id: clavier
        focus: true
        Keys.onEscapePressed: fenetre.fermer()
        Keys.onLeftPressed: fenetre.mode = (fenetre.mode + 2) % 3
        Keys.onRightPressed: fenetre.mode = (fenetre.mode + 1) % 3
        Keys.onReturnPressed: fenetre.capturer()
        Keys.onEnterPressed: fenetre.capturer()
        Keys.onSpacePressed: fenetre.capturer()
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_P) {
                fenetre.pointeur = !fenetre.pointeur;
                ev.accepted = true;
            }
        }
    }

    Panneau {
        id: panneau
        ouvert: fenetre.ouvert
        origine: Item.Bottom
        // Pilule : marge 12 autour des boutons de 48, rayons concentriques (36 − 12 = 24)
        arrondi: height / 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 64

        Row {
            padding: Theme.espace.m
            spacing: Theme.espace.s

            Repeater {
                model: fenetre.modes
                Bouton {
                    id: choix
                    required property var modelData
                    required property int index
                    readonly property bool coche: fenetre.mode === index
                    width: 96
                    height: Theme.centre.bouton
                    fond: coche ? Theme.accent : Theme.inactif
                    fondSurvol: Theme.survol
                    Accessible.name: modelData.titre
                    onClicked: fenetre.mode = index
                    contentItem: Row {
                        spacing: Theme.espace.s
                        leftPadding: (choix.width - implicitWidth) / 2
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            nom: choix.modelData.icone
                            couleur: choix.coche ? Theme.surAccent : Theme.texte
                        }
                        Texte {
                            anchors.verticalCenter: parent.verticalCenter
                            text: choix.modelData.titre
                            font.weight: Theme.poidsFort
                            color: choix.coche ? Theme.surAccent : Theme.texte
                        }
                    }
                }
            }

            Item {
                width: Theme.espace.s
                height: 1
            }

            // Pointeur dans la capture (sans effet en mode Fenêtre)
            Bouton {
                width: Theme.centre.bouton
                height: Theme.centre.bouton
                fond: fenetre.pointeur ? Theme.accent : Theme.inactif
                opacity: fenetre.mode === 2 ? 0.4 : 1
                enabled: fenetre.mode !== 2
                Accessible.name: "Afficher le pointeur"
                onClicked: fenetre.pointeur = !fenetre.pointeur
                contentItem: Item {
                    Icone {
                        anchors.centerIn: parent
                        nom: "souris"
                        couleur: fenetre.pointeur ? Theme.surAccent : Theme.texte
                    }
                }
            }

            // Bouton de capture
            Bouton {
                width: Theme.centre.bouton
                height: Theme.centre.bouton
                fond: Theme.accent
                Accessible.name: "Capturer"
                onClicked: fenetre.capturer()
                contentItem: Item {
                    Icone {
                        anchors.centerIn: parent
                        nom: "capture"
                        taille: 20
                        couleur: Theme.surAccent
                    }
                }
            }

            BoutonRond {
                anchors.verticalCenter: parent.verticalCenter
                icone: "fermer"
                Accessible.name: "Fermer"
                onClicked: fenetre.fermer()
            }
        }
    }
}
