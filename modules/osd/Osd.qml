import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// OSD volume / luminosité : pilule 320×56 en bas au centre (64 px du bord), sur l'écran actif.
// Disparaît après 1,5 s sans action. Rien à cliquer.
PanelWindow {
    id: fenetre

    property string type: "son"     // "son" | "luminosite"
    property bool montre: false

    function montrer(t) {
        type = t;
        montre = true;
        delai.restart();
    }

    Connections {
        target: Audio
        function onVolumeChange() {
            // Pas d'OSD quand on règle depuis la page Réglages de la pastille (comme GNOME)
            if (Etat.panneau !== "centre")
                fenetre.montrer("son");
        }
    }
    Connections {
        target: Luminosite
        function onChange() {
            if (Etat.panneau !== "centre")
                fenetre.montrer("luminosite");
        }
    }

    Timer {
        id: delai
        interval: 1500
        onTriggered: fenetre.montre = false
    }

    screen: Etat.ecranActif
    visible: montre || pilule.opacity > 0
    anchors.bottom: true
    margins.bottom: 64 - marge
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 320 + 2 * marge
    implicitHeight: 56 + 2 * marge
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-niri-osd"

    readonly property int marge: 24
    readonly property bool muet: type === "son" && Audio.muet
    readonly property real valeur: type === "son" ? Audio.volume : Luminosite.niveau

    RectangularShadow {
        anchors.fill: pilule
        radius: pilule.radius
        offset.y: 8
        blur: 24
        color: Theme.alpha(Theme.ombre, 0.7)
        opacity: pilule.opacity
    }

    Rectangle {
        id: pilule
        x: fenetre.marge
        y: fenetre.marge + (fenetre.montre ? 0 : Theme.decalageMax)
        width: 320
        height: 56
        radius: height / 2
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        opacity: fenetre.montre ? 1 : 0

        Behavior on opacity {
            Anim {
                ouverture: fenetre.montre
            }
        }
        Behavior on y {
            Anim {
                ouverture: fenetre.montre
            }
        }

        Icone {
            id: icone
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            nom: fenetre.type === "son" ? Audio.icone : "soleil"
            taille: 20
        }

        Rectangle {
            id: jauge
            anchors.left: icone.right
            anchors.leftMargin: 16
            anchors.right: valeurTexte.left
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            height: 6
            radius: height / 2
            color: Theme.piste
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, fenetre.valeur))
                height: parent.height
                radius: height / 2
                color: fenetre.muet ? Theme.texteDiscret : Theme.texte
                opacity: fenetre.muet ? 0.5 : 1
                Behavior on width {
                    NumberAnimation {
                        duration: 100
                    }
                }
            }
        }

        Texte {
            id: valeurTexte
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            text: fenetre.muet ? "Muet" : Math.round(fenetre.valeur * 100)
            font.weight: Theme.poidsFort
            color: Theme.texteSecondaire
        }
    }
}
