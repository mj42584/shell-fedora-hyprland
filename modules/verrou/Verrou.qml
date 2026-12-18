import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs
import qs.services

// Verrouillage (WlSessionLock + PAM). swayidle l'appelle après 5 min d'inactivité
// (ignoré quand l'anti-veille est actif) :
//   qs -c shell-fedora-niri ipc call verrou inactivite
Scope {
    id: root

    // Partagés entre les écrans
    property string motDePasse: ""
    property string erreur: ""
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
        pam.start();
    }

    IpcHandler {
        target: "verrou"
        function verrouiller(): void {
            root.verrouiller();
        }
        function inactivite(): void {
            if (!AntiVeille.actif)
                root.verrouiller();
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
                Etat.verrouille = false;
            } else {
                root.erreur = "Mot de passe incorrect. Veuillez réessayer.";
            }
            root.motDePasse = "";
        }
        onError: e => {
            root.erreur = "Authentification impossible (" + PamError.toString(e) + ")";
            root.motDePasse = "";
        }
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
        onLockedChanged: if (!locked) root.erreur = ""

        WlSessionLockSurface {
            color: Theme.fondRepli
            EcranVerrou {
                anchors.fill: parent
                verrou: root
            }
        }
    }
}
