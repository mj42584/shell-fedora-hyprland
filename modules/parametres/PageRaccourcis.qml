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
    // Noms donnés par outils/raccourcis.py
    readonly property var noms: ({ "ou": Langue.tr("ou"), "Maj": Langue.tr("Maj"), "Impr. écran": Langue.tr("Impr. écran"), "Entrée": Langue.tr("Entrée"), "Espace": Langue.tr("Espace"), "Échap": Langue.tr("Échap") })

    Process {
        id: lecture
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.touches = JSON.parse(text);
                    page.etat = Langue.tr("Lus dans hyprland.lua à %1", Qt.formatTime(new Date(), "HH:mm:ss"));
                } catch (e) {
                    page.touches = {};
                    page.etat = Langue.tr("hyprland.lua est introuvable ou illisible");
                }
            }
        }
    }

    Groupe {
        Repeater {
            model: [
                { nom: Langue.tr("Lanceur"), cle: "lanceur" },
                { nom: Langue.tr("Presse-papiers, émojis"), cle: "glyphes" },
                { nom: Langue.tr("Changer d’application"), cle: "applis" },
                { nom: Langue.tr("Fenêtres de l’application"), cle: "fenetres" },
                { nom: Langue.tr("Plein écran"), cle: "pleinecran" },
                { nom: Langue.tr("Verrouiller"), cle: "verrou" },
                { nom: Langue.tr("Vue d’ensemble"), cle: "vue" },
                { nom: Langue.tr("Capture d’écran"), cle: "capture" }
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
                            text: page.noms[parent.modelData] ?? parent.modelData
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                        }
                    }
                }
                Texte {
                    visible: page.etat !== "" && !page.touches[ligne.modelData.cle]?.length
                    text: Langue.tr("Introuvable")
                    color: Theme.texteDiscret
                }
            }
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: Langue.tr("Actualiser les raccourcis")
            sousTitre: page.etat
            BoutonPilule {
                texte: Langue.tr("Actualiser")
                onClicked: page.lire(true)
            }
        }
        LigneBloc {
            titre: Langue.tr("Modifier les raccourcis")
            sousTitre: Langue.tr("Ils sont définis dans hyprland.lua")
            BoutonPilule {
                texte: Langue.tr("Ouvrir le fichier")
                onClicked: Quickshell.execDetached(["xdg-open", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr/hyprland.lua"])
            }
        }
    }
}
