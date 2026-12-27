//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import qs

// Greeter de shell-fedora-hyprland : l'écran de connexion, dans le style de la pastille ouverte.
// Lancé par greetd dans un Hyprland minimal (greeter/hyprland.lua, greeter/lancer.sh).
// Essai sans greetd : outils/essai-greeter.sh (fenêtre + faux greetd).
ShellRoot {
    id: racine

    // Pas de rechargement à chaud : SELinux refuse à greetd (xdm_t) de surveiller les fichiers de /etc,
    // et un écran de connexion n'a pas à se recharger tout seul.
    settings.watchFiles: false

    readonly property bool essai: Quickshell.env("GREETER_ESSAI") === "1"
    readonly property string fichierEtat: Quickshell.env("GREETER_ETAT") || (Quickshell.env("HOME") || "/var/lib/greetd") + "/shell-fedora-hyprland.json"

    // [{ identifiant, nom }] et [{ nom, commande: [], fichier, bureaux }]
    property var utilisateurs: []
    property var sessions: []
    property int indexUtilisateur: 0
    property int indexSession: 0
    readonly property var utilisateur: utilisateurs[indexUtilisateur] ?? null
    readonly property var session: sessions[indexSession] ?? null

    property string erreur: ""
    property string motDePasse: ""
    // Authentification en cours (de la saisie au lancement)
    property bool occupe: false
    // La session démarre : l'écran s'efface avant de laisser la place
    property bool depart: false
    // Incrémenté à chaque échec : le champ tremble
    property int echecs: 0

    // Dernier utilisateur et dernière session (le greeter écrit chez greetd, dans /var/lib/greetd)
    property var etat: ({})
    FileView {
        id: fichier
        path: racine.fichierEtat
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                racine.etat = JSON.parse(text());
            } catch (e) {
                racine.etat = {};
            }
            racine.choisirDefauts();
        }
    }
    function enregistrer() {
        fichier.setText(JSON.stringify({
            utilisateur: utilisateur?.identifiant ?? "",
            session: session?.fichier ?? ""
        }, null, 2) + "\n");
    }
    function choisirDefauts() {
        const u = utilisateurs.findIndex(x => x.identifiant === etat.utilisateur);
        if (u >= 0)
            indexUtilisateur = u;
        const s = sessions.findIndex(x => x.fichier === (Theme.profil?.session || etat.session));
        if (s >= 0)
            indexSession = s;
    }

    // Comptes humains : UID 1000 à 59999, avec un vrai shell
    Process {
        running: true
        command: ["getent", "passwd"]
        stdout: StdioCollector {
            onStreamFinished: {
                const liste = [];
                for (const ligne of text.split("\n")) {
                    const c = ligne.split(":");
                    const uid = parseInt(c[2]);
                    if (c.length < 7 || uid < 1000 || uid >= 60000 || /(nologin|false)$/.test(c[6]))
                        continue;
                    liste.push({
                        identifiant: c[0],
                        nom: (c[4] ?? "").split(",")[0] || c[0]
                    });
                }
                racine.utilisateurs = liste;
                racine.choisirDefauts();
            }
        }
    }

    // Sessions Wayland installées (une ligne par fichier .desktop : fichier, Name, Exec, DesktopNames)
    Process {
        running: true
        command: ["sh", "-c", "for f in /usr/share/wayland-sessions/*.desktop; do " + "grep -qE '^(NoDisplay|Hidden)=true' \"$f\" && continue; " + "printf '%s\\t%s\\t%s\\t%s\\n' \"$(basename \"$f\" .desktop)\" " + "\"$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-)\" " + "\"$(grep -m1 '^Exec=' \"$f\" | cut -d= -f2-)\" " + "\"$(grep -m1 '^DesktopNames=' \"$f\" | cut -d= -f2-)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const liste = [];
                for (const ligne of text.split("\n")) {
                    const c = ligne.split("\t");
                    if (c.length < 4 || !c[2])
                        continue;
                    liste.push({
                        fichier: c[0],
                        nom: c[1] || c[0],
                        commande: c[2].trim().split(/\s+/),
                        bureaux: c[3].replace(/;+$/, "").replace(/;/g, ":")
                    });
                }
                // Hyprland d'abord, puis l'ordre alphabétique
                const h = s => s.fichier.startsWith("hyprland");
                liste.sort((a, b) => h(b) - h(a) || a.nom.localeCompare(b.nom));
                racine.sessions = liste;
                racine.choisirDefauts();
            }
        }
    }

    function connecter(texte) {
        if (occupe || !utilisateur || !session || texte === "")
            return;
        erreur = "";
        motDePasse = texte;
        occupe = true;
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        Greetd.createSession(utilisateur.identifiant);
    }

    // Après un mauvais mot de passe, Quickshell referme lui-même la session greetd ;
    // dans les autres cas (erreur, invite inattendue), on l'annule.
    function echec(message, annuler) {
        erreur = message;
        motDePasse = "";
        occupe = false;
        echecs++;
        if (annuler && Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
    }

    Connections {
        target: Greetd

        function onAuthMessage(message, erreurPam, reponseAttendue, echo) {
            if (erreurPam && !reponseAttendue) {
                racine.erreur = message;
                return;
            }
            if (reponseAttendue) {
                // Une seule invite attendue : le mot de passe. Une seconde (OTP, changement de mot de passe)
                // n'est pas gérée ici : on l'affiche et on annule.
                if (racine.motDePasse === "") {
                    racine.echec(message || Langue.tr("Étape d’authentification non prise en charge"), true);
                    return;
                }
                Greetd.respond(racine.motDePasse);
                racine.motDePasse = "";
            }
        }
        function onAuthFailure(message) {
            racine.echec(Langue.tr("Mot de passe incorrect"), false);
        }
        function onError(message) {
            racine.echec(Langue.tr("Connexion impossible (%1)", message), true);
        }
        function onReadyToLaunch() {
            racine.enregistrer();
            racine.depart = true;
            lancement.start();
        }
    }

    // Laisse le temps à la carte de redevenir pastille, puis au fondu de sortie
    Timer {
        id: lancement
        interval: 900
        onTriggered: {
            const env = ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=" + racine.session.fichier];
            if (racine.session.bureaux)
                env.push("XDG_CURRENT_DESKTOP=" + racine.session.bureaux);
            // La sortie du compositeur part au journal (journalctl -t session) au lieu de défiler, lentement,
            // en texte sur la console pendant le démarrage (Hyprland en écrit des pages)
            Greetd.launch(["systemd-cat", "-t", "session"].concat(racine.session.commande), env);
        }
    }

    // Un écran de connexion par écran ; le formulaire sur le premier, les autres montrent l'heure.
    Variants {
        model: racine.essai ? [Quickshell.screens[0]] : Quickshell.screens

        Loader {
            id: chargeur
            required property var modelData
            readonly property bool principal: modelData === Quickshell.screens[0]
            sourceComponent: racine.essai ? fenetreEssai : surface

            Component {
                id: surface
                PanelWindow {
                    screen: chargeur.modelData
                    color: "black"
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.namespace: "shell-fedora-hyprland-greeter"
                    WlrLayershell.keyboardFocus: chargeur.principal ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                    Ecran {
                        anchors.fill: parent
                        greeter: racine
                        principal: chargeur.principal
                    }
                }
            }
            Component {
                id: fenetreEssai
                FloatingWindow {
                    title: "Greeter (essai)"
                    color: "black"
                    implicitWidth: 1280
                    implicitHeight: 800
                    Ecran {
                        anchors.fill: parent
                        greeter: racine
                        principal: true
                    }
                }
            }
        }
    }
}
