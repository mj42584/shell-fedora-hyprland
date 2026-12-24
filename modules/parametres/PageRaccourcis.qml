import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.composants

// Page « Raccourcis » : les touches lues dans hyprland.lua (outils/raccourcis.py), où elles se changent
Page {
    id: page
    property var touches: ({})
    property string etat: ""

    // Relu à chaque ouverture ; « Actualiser » recharge d'abord la configuration dans Hyprland
    function lire(recharger) {
        lecture.command = ["sh", "-c", (recharger ? "hyprctl reload >/dev/null; " : "") + 'exec python3 "$1"', "sh", Quickshell.shellPath("outils/raccourcis.py")];
        lecture.running = true;
    }
    Component.onCompleted: lire(false)

    Process {
        id: lecture
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.touches = JSON.parse(text);
                    page.etat = "Lus dans hyprland.lua à " + Qt.formatTime(new Date(), "HH:mm:ss");
                } catch (e) {
                    page.touches = {};
                    page.etat = "hyprland.lua est introuvable ou illisible";
                }
            }
        }
    }

    Groupe {
        Repeater {
            model: [
                { nom: "Lanceur", cle: "lanceur" },
                { nom: "Presse-papiers, émojis", cle: "glyphes" },
                { nom: "Changer d’application", cle: "applis" },
                { nom: "Fenêtres de l’application", cle: "fenetres" },
                { nom: "Plein écran", cle: "pleinecran" },
                { nom: "Verrouiller", cle: "verrou" },
                { nom: "Vue d’ensemble", cle: "vue" },
                { nom: "Capture d’écran", cle: "capture" }
            ]
            LigneBloc {
                id: ligne
                required property var modelData
                required property int index
                premiere: index === 0
                titre: modelData.nom
                Repeater {
                    // Une action peut avoir plusieurs raccourcis : « Super D ou Super Espace »
                    model: (page.touches[ligne.modelData.cle] ?? []).reduce((liste, t) => liste.length ? liste.concat("ou", t) : t, [])
                    Rectangle {
                        required property string modelData
                        width: Math.max(26, touche.implicitWidth + 16)
                        height: 26
                        radius: Theme.interieur(Theme.arrondi.fenetre, 5)
                        color: modelData === "ou" ? "transparent" : Theme.bouton
                        Texte {
                            id: touche
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                        }
                    }
                }
                Texte {
                    visible: page.etat !== "" && !page.touches[ligne.modelData.cle]?.length
                    text: "Introuvable"
                    color: Theme.texteDiscret
                }
            }
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: "Actualiser les raccourcis"
            sousTitre: page.etat
            BoutonPilule {
                texte: "Actualiser"
                onClicked: page.lire(true)
            }
        }
        LigneBloc {
            titre: "Modifier les raccourcis"
            sousTitre: "Ils sont définis dans hyprland.lua"
            BoutonPilule {
                texte: "Ouvrir le fichier"
                onClicked: Quickshell.execDetached(["xdg-open", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr/hyprland.lua"])
            }
        }
    }
}
