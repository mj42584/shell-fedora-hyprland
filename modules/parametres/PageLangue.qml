import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.composants

// Page « Langue » : les traductions du dossier traductions/, une par fichier (voir Langue.qml), et le clavier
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

    // Claviers de xkeyboard-config, dans la langue du shell (outils/claviers.py)
    property var claviers: []
    readonly property string disposition: Hypr.clavier.split(":")[0]
    readonly property string variante: Hypr.clavier.split(":")[1] ?? ""
    readonly property string langueNoms: Langue.code
    // La commande est écrite ici : une liaison garderait encore l'ancienne langue au moment de relancer
    onLangueNomsChanged: {
        lecture.running = false;
        lecture.command = ["python3", Quickshell.shellPath("outils/claviers.py"), "lister", langueNoms];
        lecture.running = true;
    }
    Process {
        id: lecture
        stdout: StdioCollector {
            onStreamFinished: page.claviers = text ? JSON.parse(text) : []
        }
    }
    function enListe(claviers, vide) {
        return [{ id: "", nom: vide }].concat(claviers.map(c => ({ id: c.id, nom: c.nom })).sort((a, b) => a.nom.localeCompare(b.nom)));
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
        // Des lignes neuves quand leur liste change : changer le modèle d'une liste déroulante oublie son choix
        Repeater {
            model: page.claviers.length ? [page.claviers] : []
            LigneListe {
                required property var modelData
                premiere: true
                titre: Langue.tr("Clavier")
                sousTitre: Langue.tr("Changé tout de suite, dans toutes les applis. L’écran de connexion garde celui du système")
                largeur: 300
                choix: page.enListe(modelData, Langue.tr("Celui de hyprland.lua"))
                valeur: page.disposition
                onChoisi: id => Config.clavier = id
            }
        }
        Repeater {
            model: page.claviers.filter(c => c.id === page.disposition && c.variantes.length)
            LigneListe {
                required property var modelData
                titre: Langue.tr("Variante")
                largeur: 380
                choix: page.enListe(modelData.variantes, Langue.tr("Aucune"))
                valeur: page.variante
                onChoisi: id => Config.clavier = modelData.id + (id ? ":" + id : "")
            }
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
