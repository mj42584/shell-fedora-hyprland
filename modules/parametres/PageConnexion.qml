import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.composants

// Page « Écran de connexion » : ce que le shell recopie pour le greeter (outils/greeter-sync.sh)
Page {
    id: page

    property var sessions: []
    property bool installe: true

    // Sessions proposées (nom du fichier, Name), et le greeter est-il installé ?
    Process {
        running: true
        command: ["sh", "-c", "[ -w /etc/greetd/shell-fedora-niri/theme ] && echo oui || echo non\n"
            + "for f in /usr/share/wayland-sessions/*.desktop; do [ -f \"$f\" ] || continue; grep -qE '^(NoDisplay|Hidden)=true' \"$f\" && continue;"
            + " printf '%s\\t%s\\n' \"$(basename \"$f\" .desktop)\" \"$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lignes = text.trim().split("\n");
                page.installe = lignes[0] === "oui";
                page.sessions = lignes.slice(1).map(l => l.split("\t")).map(([id, nom]) => ({ id: id, nom: nom || id }));
            }
        }
    }

    DialogueFichier {
        id: dialogue
        onChoisi: chemin => copie.exec(["cp", "--", chemin, Quickshell.env("HOME") + "/.face"])
    }
    Process {
        id: copie
        onExited: code => {
            if (code !== 0)
                return;
            Utilisateur.relirePhoto();
            Theme.synchroniserGreeter();
        }
    }

    Groupe {
        visible: !page.installe
        LigneBloc {
            premiere: true
            titre: "L’écran de connexion du shell n’est pas installé"
            sousTitre: "Lance greeter/installer.sh depuis le dossier du shell ; ces réglages s’appliqueront ensuite."
        }
    }
    Groupe {
        LigneBascule {
            premiere: true
            cle: "connexionSuit"
            titre: "Même fond et mêmes couleurs que le bureau"
            sousTitre: "Sinon, le fond de la lune et les couleurs d’origine du shell"
        }
        LigneListe {
            cle: "connexionSession"
            titre: "Session par défaut"
            choix: page.sessions.concat([{ id: "", nom: "Dernière utilisée" }])
        }
        LigneBloc {
            titre: "Photo du compte"
            sousTitre: "~/.face"
            Avatar {
                taille: 34
            }
            BoutonPilule {
                visible: Utilisateur.avatar !== ""
                texte: "Retirer"
                enabled: !copie.running
                // À la corbeille : c'est peut-être la seule copie de l'image
                onClicked: copie.exec(["gio", "trash", "--", Quickshell.env("HOME") + "/.face"])
            }
            BoutonPilule {
                texte: "Changer…"
                enabled: !dialogue.running
                onClicked: dialogue.demander("Photo du compte", dialogue.images)
            }
        }
    }
}
