import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Page « Logiciels par défaut » (outils/defauts.py) : les mêmes réglages que GNOME, relus à chaque ouverture.
// Le terminal est à part : c'est celui du shell (Config.terminal)
Page {
    id: page
    // Lus une fois : changer le modèle d'une liste déroulante oublie son choix
    property var applis: null
    property var terminaux: []
    property var actuels: ({})
    property string erreur: ""

    readonly property string terminal: {
        const c = Array.from(Config.terminal);
        const nom = c[0]?.split("/").pop() ?? "";
        return (terminaux.find(t => t.commande.join(" ") === c.join(" ")) ?? terminaux.find(t => t.commande[0].split("/").pop() === nom))?.id ?? nom;
    }

    function nomDe(id) {
        return DesktopEntries.byId(id)?.name ?? id;
    }
    // Applique le choix s'il y en a un, puis relit ce qui vaut vraiment
    property var attente: null
    function lire(sorte, id) {
        if (lecture.running) {
            attente = [sorte, id];
            return;
        }
        lecture.command = ["sh", "-c", '[ -z "$2" ] || python3 "$1" choisir "$2" "$3" || echec=1; python3 "$1" lister; exit "${echec:-0}"', "sh", Quickshell.shellPath("outils/defauts.py"), sorte, id];
        lecture.running = true;
    }
    function choisir(sorte, id) {
        if (sorte === "terminal") {
            Config.terminal = terminaux.find(t => t.id === id).commande;
            return;
        }
        actuels = Object.assign({}, actuels, { [sorte]: id });
        lire(sorte, id);
    }
    Component.onCompleted: lire("", "")

    Process {
        id: lecture
        stdout: StdioCollector {
            onStreamFinished: {
                if (page.attente)
                    return;
                const r = JSON.parse(text);
                page.actuels = r.actuels;
                if (!page.applis) {
                    page.terminaux = r.terminaux;
                    page.applis = Object.assign(r.applis, { terminal: r.terminaux.map(t => t.id) });
                }
            }
        }
        onExited: code => {
            page.erreur = code ? "Le choix n’a pas pu être enregistré" : "";
            const a = page.attente;
            page.attente = null;
            if (a)
                page.lire(a[0], a[1]);
        }
    }

    Texte {
        width: parent.width
        wrapMode: Text.Wrap
        text: page.erreur || "L’appli qui s’ouvre pour un lien ou un fichier, dans le shell comme dans les autres applis."
        color: page.erreur ? Theme.erreur : Theme.texteSecondaire
    }
    Groupe {
        Repeater {
            model: [
                { sorte: "web", titre: "Navigateur web" },
                { sorte: "courriel", titre: "Courriel" },
                { sorte: "agenda", titre: "Agenda" },
                { sorte: "fichiers", titre: "Fichiers", sousTitre: "Pour ouvrir un dossier" },
                { sorte: "photos", titre: "Photos" },
                { sorte: "musique", titre: "Musique" },
                { sorte: "videos", titre: "Vidéos" },
                { sorte: "pdf", titre: "PDF" },
                { sorte: "texte", titre: "Texte" },
                { sorte: "terminal", titre: "Terminal", sousTitre: "Pour ce que le shell y lance ; un raccourci vers un terminal reste dans hyprland.lua" }
            ]
            LigneListe {
                id: ligne
                required property var modelData
                required property int index
                readonly property string appli: modelData.sorte === "terminal" ? page.terminal : page.actuels[modelData.sorte] ?? ""
                premiere: index === 0
                enabled: choix.length > 0
                titre: modelData.titre
                sousTitre: modelData.sousTitre ?? ""
                choix: (page.applis?.[modelData.sorte] ?? []).map(id => ({ id: id, nom: page.nomDe(id) })).sort((a, b) => a.nom.localeCompare(b.nom))
                valeur: appli || (!page.applis ? "" : choix.length ? "Choisir…" : "Aucune appli")
                onChoisi: id => page.choisir(modelData.sorte, id)
                gauche: IconImage {
                    implicitSize: 32
                    source: Icones.chemin(DesktopEntries.byId(ligne.appli)?.icon || "application-x-executable", "application-x-executable")
                }
            }
        }
    }
}
