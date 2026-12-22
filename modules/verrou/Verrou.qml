import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs
import qs.services

// Verrouillage (WlSessionLock + PAM). swayidle l'appelle après 5 min d'inactivité
// (ignoré quand l'anti-veille est actif ; animé, voir Etat.verrouiller) :
//   qs -c shell-fedora-niri ipc call verrou inactivite
// « verrou verrouiller » (signal lock, avant la veille) verrouille tout de suite, sans animation.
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
        function inactivite(): void {
            if (!AntiVeille.actif)
                Etat.verrouiller();     // animé : rien ne presse
        }
        // Lu par outils/maj.py : il ne relance pas qs tant que l'écran est verrouillé
        function etat(): string {
            return Etat.verrouille || Etat.voileVerrou ? "verrouille" : "ouvert";
        }
    }

    PamContext {
        id: pam
        config: "shell-fedora-niri"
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
                root.erreur = "Mot de passe incorrect. Veuillez réessayer.";
            }
            root.motDePasse = "";
        }
        onError: e => {
            root.erreur = "Authentification impossible (" + PamError.toString(e) + ")";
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
