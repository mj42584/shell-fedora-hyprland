import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.composants

// Page « Icônes et curseur » : les thèmes installés (outils/apparence.py), relus à chaque ouverture
Page {
    id: page
    property var themes: ({ icones: [], curseurs: [], actuel: { curseur: "", taille: 24 } })
    // Rien choisi ici : le curseur du moment
    readonly property string curseur: Config.curseur || themes.actuel.curseur
    readonly property int taille: Config.curseur ? Config.curseurTaille : themes.actuel.taille

    function choisirCurseur(id, t) {
        Config.curseurTaille = t;
        Config.curseur = id;
    }

    Process {
        running: true
        command: ["python3", Quickshell.shellPath("outils/apparence.py"), "lister"]
        stdout: StdioCollector {
            onStreamFinished: page.themes = JSON.parse(text)
        }
    }

    Column {
        width: parent.width
        spacing: 10
        Texte {
            text: Langue.tr("Curseur de la souris")
            font.weight: Theme.poidsFort
        }
        ChoixTheme {
            choix: page.themes.curseurs
            valeur: page.curseur
            onChoisi: id => page.choisirCurseur(id, page.taille)
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: Langue.tr("Taille du curseur")
            Segments {
                enabled: page.curseur !== ""
                choix: [{ id: 24, nom: Langue.tr("Normal") }, { id: 32, nom: Langue.tr("Grand") }, { id: 48, nom: Langue.tr("Très grand") }]
                valeur: page.taille
                onChoisi: id => page.choisirCurseur(page.curseur, id)
            }
        }
    }

    Column {
        width: parent.width
        spacing: 10
        Texte {
            text: Langue.tr("Icônes des applis")
            font.weight: Theme.poidsFort
        }
        Texte {
            width: parent.width
            wrapMode: Text.Wrap
            text: Langue.tr("Dans le dock, le lanceur, les notifications et les applis. Les symboles du shell restent en Papirus.")
            color: Theme.texteSecondaire
        }
        ChoixTheme {
            choix: page.themes.icones
            valeur: Icones.theme
            onChoisi: id => Icones.choisir(id)
        }
    }

    Groupe {
        LigneBloc {
            premiere: true
            titre: Langue.tr("Ajouter un thème")
            sousTitre: Langue.tr("Décompresse-le dans ~/.local/share/icons, puis rouvre cette page")
            BoutonPilule {
                texte: Langue.tr("Ouvrir le dossier")
                onClicked: Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && xdg-open "$1"', "sh", (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/icons"])
            }
        }
    }
}
