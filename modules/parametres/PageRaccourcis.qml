import QtQuick
import Quickshell
import qs
import qs.composants

// Page « Raccourcis » : ceux que pose install.sh ; ils se changent dans hyprland.lua
Page {
    Groupe {
        Repeater {
            model: [
                { nom: "Lanceur", touches: ["Super", "D"] },
                { nom: "Presse-papiers, émojis", touches: ["Super", "V"] },
                { nom: "Plein écran", touches: ["Super", "Z"] },
                { nom: "Verrouiller", touches: ["Super", "L"] },
                { nom: "Vue d’ensemble", touches: ["Super", "O"] },
                { nom: "Capture d’écran", touches: ["Impr. écran"] }
            ]
            LigneBloc {
                id: ligne
                required property var modelData
                required property int index
                premiere: index === 0
                titre: modelData.nom
                Repeater {
                    model: ligne.modelData.touches
                    Rectangle {
                        required property string modelData
                        width: Math.max(26, touche.implicitWidth + 16)
                        height: 26
                        radius: Theme.interieur(Theme.arrondi.fenetre, 5)
                        color: Theme.bouton
                        Texte {
                            id: touche
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                        }
                    }
                }
            }
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: "Modifier les raccourcis"
            sousTitre: "Ils sont définis dans hyprland.lua"
            BoutonPilule {
                texte: "Ouvrir le fichier"
                onClicked: Quickshell.execDetached(["xdg-open", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr/hyprland.lua"])
            }
        }
    }
}
