pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Mises à jour du shell et de ses briques (Hyprland, Quickshell, matugen, Papirus).
// Tout le travail est dans outils/maj.py, lancé à part de qs : il survit au redémarrage du shell et peut le réparer.
// Ici : son état (maj.json, écrit par lui seul), la vérification périodique et l'alerte ; l'interface est la page
// « Mises à jour » des paramètres (modules/parametres/PageMaj.qml).
Singleton {
    id: root

    property var etat: ({})
    readonly property var briques: etat.briques ?? []
    readonly property var dispo: briques.filter(b => b.dispo)
    // Mise à jour en cours ou finie, pas encore refermée : { etapes, tests, fini, forcer, erreur }
    readonly property var course: etat.course ?? null
    readonly property bool verification: verificateur.running
    // Blocage demandé, en attendant le mot de passe et dnf
    readonly property bool blocage: bloqueur.running

    readonly property string programme: Quickshell.shellPath("outils/maj.py")

    // maj.py écrit lui-même une partie des textes de la page : il lui faut la langue
    readonly property var environnement: ({ SHELL_LANGUE: Langue.code })
    function lancer(args) {
        Quickshell.execDetached({ command: [programme].concat(args), environment: environnement });
    }

    function ouvrir() {
        Etat.ouvrirParametres("maj");
    }
    function verifier() {
        verificateur.running = true;
    }
    function installer(ids, forcer) {
        lancer(["installer"].concat(forcer ? ["--forcer"] : [], ids));
    }
    function revenir(id) {
        lancer(["retour"].concat(id ? [String(id)] : []));
    }
    // Referme le résultat (« Terminé »)
    function terminer() {
        if (course?.fini)
            lancer(["fermer"]);
    }
    function bloquer(oui) {
        bloqueur.command = [programme, oui ? "bloquer" : "debloquer"];
        bloqueur.running = true;
    }
    // hyprpm demande le mot de passe et compile : dans un terminal
    function recompilerVue() {
        Quickshell.execDetached(Config.terminal.concat(["sh", "-c", "hyprpm update && hyprpm reload && hyprctl reload; echo; echo \"$1\"; read _", "sh", Langue.tr("Entrée pour fermer")]));
    }

    Process {
        id: verificateur
        command: [root.programme, "verifier"]
        environment: root.environnement
        onExited: if (root.alerteDue) {
            root.alerteDue = false;
            alerte.restart();
        }
    }
    Process {
        id: bloqueur
        environment: root.environnement
    }

    FileView {
        id: fichier
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/shell-fedora-hyprland/maj.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.etat = JSON.parse(text());
            } catch (e) {
                console.warn("maj.json illisible :", e);
            }
            root.demarrer();
        }
        onLoadFailed: root.demarrer()
    }

    // Au premier chargement : qs vient d'être relancé par une mise à jour → la fenêtre revient où elle en était.
    // Si elle a été interrompue (PC éteint), verifier() l'efface.
    property bool demarre: false
    function demarrer() {
        if (demarre)
            return;
        demarre = true;
        if (course)
            ouvrir();
        if (course && !course.fini)
            verifier();
    }

    // ---- Vérification périodique ----
    readonly property int periode: ({ jour: 86400, semaine: 7 * 86400 })[Config.majVerifier] ?? 0
    property bool alerteDue: false
    // Deux minutes après le démarrage (le réseau est là), puis toutes les heures
    Timer {
        interval: 120000
        running: root.periode > 0
        onTriggered: root.verifierSiBesoin()
    }
    Timer {
        interval: 3600000
        repeat: true
        running: root.periode > 0
        onTriggered: root.verifierSiBesoin()
    }
    function verifierSiBesoin() {
        if (verification || course || Date.now() / 1000 - (etat.verifie ?? 0) < periode)
            return;
        alerteDue = true;
        verifier();
    }

    // Une alerte par nouvelle version, pas une par vérification (`nouvelles` : absentes de la vérification d'avant)
    Timer {
        id: alerte
        interval: 500 // le temps de relire maj.json
        onTriggered: {
            const testees = Config.majAlerte === "testees";
            const n = root.dispo.filter(b => root.etat.nouvelles?.includes(b.id) && (!testees || b.avis === "teste"));
            if (Config.majAlerte === "jamais" || n.length === 0 || Etat.parametres === "maj")
                return;
            notification.command = ["notify-send", "-a", Langue.tr("Mises à jour"), "-i", "system-software-update", "-A", "default=" + Langue.tr("Voir"), "-A", "voir=" + Langue.tr("Voir"),
                n.length > 1 ? Langue.tr("%1 mises à jour pour ton shell", n.length) : Langue.tr("Une mise à jour pour ton shell"), root.resume(n)];
            notification.running = true;
        }
    }
    Process {
        id: notification
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "") root.ouvrir()
        }
    }

    function resume(liste) {
        const nb = avis => liste.filter(b => b.avis === avis).length;
        const t = nb("teste"), i = nb("inconnu"), c = nb("casse");
        return [t && (t > 1 ? Langue.tr("%1 testées", t) : Langue.tr("1 testée")), i && Langue.tr("%1 à essayer", i), c && Langue.tr("%1 à attendre", c)].filter(x => x).join(", ");
    }

    IpcHandler {
        target: "maj"
        function ouvrir(): void {
            root.ouvrir();
        }
        function verifier(): void {
            root.verifier();
        }
    }
}
