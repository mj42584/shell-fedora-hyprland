import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.composants

// Page « Langue » : les traductions du dossier traductions/, une par fichier (voir Langue.qml)
Page {
    id: page

    // Codes des fichiers trouvés ; le français est dans le code
    property list<string> codes: ["fr"]
    Process {
        running: true
        command: ["ls", Quickshell.shellPath("traductions")]
        stdout: StdioCollector {
            onStreamFinished: page.codes = ["fr"].concat(text.split("\n").filter(f => f.endsWith(".json")).map(f => f.slice(0, -5)))
        }
    }

    // Chaque langue par son propre nom : « Deutsch », « Português (Brasil) »
    function nomDe(code) {
        const l = Qt.locale(code);
        // Qt dit « American English » et « español de España »
        const nom = ({ en: "English", es: "Español" })[code] ?? (l.nativeLanguageName || code);
        return nom.charAt(0).toUpperCase() + nom.slice(1) + (code.includes("_") ? " (" + l.nativeTerritoryName + ")" : "");
    }

    Groupe {
        LigneListe {
            premiere: true
            cle: "langue"
            titre: Langue.tr("Langue du shell")
            sousTitre: Langue.tr("Changée tout de suite, à l’écran de connexion aussi. Les applis gardent celle du système")
            choix: [{ id: "", nom: Langue.tr("Celle du système") }].concat(page.codes.map(c => ({ id: c, nom: page.nomDe(c) })).sort((a, b) => a.nom.localeCompare(b.nom)))
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: Langue.tr("Ajouter une langue")
            sousTitre: Langue.tr("Un seul fichier à remplir : la marche à suivre est dans LISEZMOI.md")
            BoutonPilule {
                texte: Langue.tr("Ouvrir le dossier")
                onClicked: Quickshell.execDetached(["xdg-open", Quickshell.shellPath("traductions")])
            }
        }
    }
}
