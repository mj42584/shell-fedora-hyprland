import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Dialogue d'extinction, de redémarrage et de déconnexion (comme GNOME) : écran assombri, dialogue centré 400 px,
// compte à rebours de 60 s puis l'action.
Scope {
    id: root

    readonly property bool ouvert: Etat.extinction !== ""
    readonly property var choix: ({
            redemarrer: { titre: Langue.tr("Redémarrer"), phrase: root.restant > 1 ? Langue.tr("Le système va redémarrer automatiquement dans %1 secondes.", root.restant) : Langue.tr("Le système va redémarrer automatiquement dans une seconde."), agir: () => Quickshell.execDetached(["systemctl", "reboot"]) },
            deconnecter: { titre: Langue.tr("Se déconnecter"), phrase: root.restant > 1 ? Langue.tr("La session va se fermer automatiquement dans %1 secondes.", root.restant) : Langue.tr("La session va se fermer automatiquement dans une seconde."), agir: () => Compositeur.quitter() }
        })[Etat.extinction] ?? { titre: Langue.tr("Éteindre"), phrase: root.restant > 1 ? Langue.tr("Le système va s’éteindre automatiquement dans %1 secondes.", root.restant) : Langue.tr("Le système va s’éteindre automatiquement dans une seconde."), agir: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    property int restant: 60

    onOuvertChanged: if (ouvert) restant = 60

    function confirmer() {
        const agir = choix.agir; // avant de fermer : « choix » suit Etat.extinction
        Etat.extinction = "";
        agir();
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
                        text: root.choix.titre
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: parent.width - 2 * parent.padding
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.choix.phrase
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
                            texte: Langue.tr("Annuler")
                            onClicked: Etat.extinction = ""
                        }
                        BoutonDialogue {
                            id: confirmation
                            width: (400 - 2 * Theme.espace.xl - Theme.espace.m) / 2
                            texte: root.choix.titre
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
