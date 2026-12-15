import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Dialogue d'extinction / redémarrage (comme GNOME) : écran assombri, dialogue centré 400 px,
// compte à rebours de 60 s puis l'action.
Scope {
    id: root

    readonly property bool ouvert: Etat.extinction !== ""
    readonly property bool redemarrer: Etat.extinction === "redemarrer"
    property int restant: 60

    onOuvertChanged: if (ouvert) restant = 60

    function confirmer() {
        const cmd = redemarrer ? "reboot" : "poweroff";
        Etat.extinction = "";
        Quickshell.execDetached(["systemctl", cmd]);
    }

    Timer {
        running: root.ouvert
        interval: 1000
        repeat: true
        onTriggered: {
            root.restant--;
            if (root.restant <= 0)
                root.confirmer();
        }
    }

    Variants {
        model: Quickshell.screens

        FondDialogue {
            id: fond
            required property ShellScreen modelData
            screen: modelData
            ouvert: root.ouvert
            principal: modelData === Etat.ecranActif
            onAnnuler: Etat.extinction = ""

            Panneau {
                anchors.centerIn: parent
                ouvert: root.ouvert

                Column {
                    width: 400
                    padding: Theme.espace.xl
                    spacing: Theme.espace.s

                    Texte {
                        width: parent.width - 2 * parent.padding
                        horizontalAlignment: Text.AlignHCenter
                        text: root.redemarrer ? "Redémarrer" : "Éteindre"
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: parent.width - 2 * parent.padding
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: (root.redemarrer ? "Le système va redémarrer automatiquement dans " : "Le système va s’éteindre automatiquement dans ") + root.restant + (root.restant > 1 ? " secondes." : " seconde.")
                        color: Theme.texteSecondaire
                    }
                    Item {
                        width: 1
                        height: Theme.espace.m
                    }
                    Row {
                        spacing: Theme.espace.m
                        BoutonDialogue {
                            width: (400 - 2 * Theme.espace.xl - Theme.espace.m) / 2
                            texte: "Annuler"
                            onClicked: Etat.extinction = ""
                        }
                        BoutonDialogue {
                            id: confirmation
                            width: (400 - 2 * Theme.espace.xl - Theme.espace.m) / 2
                            texte: root.redemarrer ? "Redémarrer" : "Éteindre"
                            principal: true
                            focus: true
                            onClicked: root.confirmer()
                        }
                    }
                }
            }
        }
    }
}
