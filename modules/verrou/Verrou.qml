import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs
import qs.services

// Verrouillage (WlSessionLock + PAM), et ce qui le déclenche tout seul (swayidle, réglé dans les paramètres).
// Par inactivité, il est animé (Etat.verrouiller) ; « ipc call verrou verrouiller », le signal lock
// et la veille verrouillent tout de suite, sans animation.
Scope {
    id: root

    // Partagés entre les écrans
    property string motDePasse: ""
    property string erreur: ""
    property bool panne: false        // PAM inutilisable (pas un mauvais mot de passe) : affiché en clair
    property bool reussi: false       // le cadenas s'ouvre, puis on déverrouille
    readonly property bool verification: pam.active

    function verrouiller() {
        Etat.fermer();
        Etat.lanceurOuvert = false;
        Etat.verrouille = true;
    }

    function deverrouiller() {
        if (pam.active || motDePasse === "")
            return;
        erreur = "";
        panne = false;
        pam.start();
    }

    IpcHandler {
        target: "verrou"
        function verrouiller(): void {
            root.verrouiller();
        }
        // Super+L : comme le bouton Verrouiller
        function animer(): void {
            Etat.verrouiller();
        }
        // Appelée par la ligne swayidle des anciennes versions dans hyprland.lua : le shell a maintenant le sien
        function inactivite(): void {}
        // Lu par outils/maj.py : il ne relance pas qs tant que l'écran est verrouillé
        function etat(): string {
            return Etat.verrouille || Etat.voileVerrou ? "verrouille" : "ouvert";
        }
    }

    // swayidle écrit un mot par événement, lu ici ; relancé quand un réglage change (Variants suit la commande).
    // Anti-veille : relancé sans les délais, puis avec, pour qu'ils repartent de zéro à la fin même si personne n'est là.
    // setpriv : il s'arrête avec le shell, même si celui-ci plante.
    Variants {
        model: [JSON.stringify(["setpriv", "--pdeathsig", "TERM", "swayidle", "-w", "lock", "echo lock"]
            .concat(!AntiVeille.actif && Config.verrouMinutes > 0 ? ["timeout", String(Config.verrouMinutes * 60), "echo verrou"] : [])
            .concat(!AntiVeille.actif && Config.ecranMinutes > 0 ? ["timeout", String(Config.ecranMinutes * 60), "echo eteindre", "resume", "echo allumer"] : [])
            .concat(!AntiVeille.actif && Config.veilleMinutes > 0 ? ["timeout", String(Config.veilleMinutes * 60), "echo veille"] : [])
            // La seconde laisse l'écran verrouillé s'afficher avant la veille
            .concat(Config.verrouAvantVeille ? ["before-sleep", "echo lock; sleep 1"] : []))]
        Process {
            required property string modelData
            running: true
            command: JSON.parse(modelData)
            // Un swayidle relancé ne sait pas que l'écran était éteint : il ne le rallumerait jamais
            onStarted: Compositeur.allumerEcrans(true)
            stdout: SplitParser {
                onRead: mot => {
                    if (mot === "lock")
                        root.verrouiller();
                    else if (mot === "allumer")
                        Compositeur.allumerEcrans(true);
                    else if (mot === "verrou")
                        Etat.verrouiller();     // animé : rien ne presse
                    else if (mot === "eteindre")
                        Compositeur.allumerEcrans(false);
                    else if (mot === "veille")
                        Quickshell.execDetached(["systemctl", "suspend"]);
                }
            }
        }
    }

    PamContext {
        id: pam
        config: "shell-fedora-hyprland"
        configDirectory: Quickshell.shellPath("pam")
        onResponseRequiredChanged: {
            if (responseRequired)
                respond(root.motDePasse);
        }
        onCompleted: resultat => {
            if (resultat === PamResult.Success) {
                root.reussi = true;
                Etat.retourVerrou = true;
                ouverture.start();
            } else {
                root.erreur = Langue.tr("Mot de passe incorrect. Veuillez réessayer.");
            }
            root.motDePasse = "";
        }
        onError: e => {
            root.erreur = Langue.tr("Authentification impossible (%1)", PamError.toString(e));
            root.panne = true;
            root.motDePasse = "";
        }
    }

    // Le temps de voir le cadenas s'ouvrir dans la pastille
    Timer {
        id: ouverture
        interval: 350
        onTriggered: Etat.verrouille = false
    }

    // Un rechargement du shell ne doit pas déverrouiller
    PersistentProperties {
        id: persistant
        reloadableId: "verrou"
        property bool verrouille: false
        onReloaded: Etat.verrouille = verrouille
    }
    Connections {
        target: Etat
        function onVerrouilleChanged() {
            persistant.verrouille = Etat.verrouille;
        }
    }

    // Relancé après un plantage, écran verrouillé : on reprend le verrou que Hyprland a gardé (allow_session_lock_restore)
    Process {
        running: true
        command: ["hyprctl", "locked"]
        stdout: StdioCollector {
            onStreamFinished: if (/\btrue\b/.test(text)) Etat.verrouille = true
        }
    }

    WlSessionLock {
        locked: Etat.verrouille
        onLockedChanged: if (!locked) {
            root.erreur = "";
            root.panne = false;
            root.reussi = false;
        }

        WlSessionLockSurface {
            id: surface
            color: Theme.fondRepli
            EcranVerrou {
                anchors.fill: parent
                verrou: root
                ecran: surface.screen
            }
        }
    }
}
