pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// État de l'interface : quel panneau est ouvert, et sur quel écran.
Singleton {
    id: root

    // "" | "centre" | "notifs" ; en pastille, c'est aussi la page affichée : "notifs" | "centre" | "lecture"
    property string panneau: ""
    // Nom de l'écran (sortie) où le panneau a été ouvert
    property string ecranPanneau: ""
    property bool lanceurOuvert: false
    // Outil de capture d'écran (Impr. écran, ou le bouton du centre de contrôle)
    property bool captureOuverte: false
    // Enregistrement d'écran en cours (wf-recorder ne passe pas par PipeWire : le témoin le lit ici)
    property bool enregistrementEcran: false
    // Panneau Super+V, par son onglet ouvert : "" | "presse" | "emojis" | "caracteres"
    property string glyphes: ""
    // "" | "eteindre" | "redemarrer"
    property string extinction: ""
    // Fenêtre des paramètres, par sa page : "" (fermée) | "fond" | "maj"
    property string parametres: ""
    function ouvrirParametres(nom) {
        fermer();
        lanceurOuvert = false;
        parametres = nom;
    }
    property bool verrouille: false
    // Verrouillage animé (20 déc.) : la barre (ou la pastille) remonte et le fond d'écran recouvre les fenêtres,
    // puis on verrouille ; au retour, le fond s'efface (les fenêtres réapparaissent) et la barre redescend.
    // L'IPC « verrou verrouiller » (swayidle, avant la veille) verrouille tout de suite, sans attendre l'animation.
    property bool voileVerrou: false
    // Déverrouillage réussi en pastille : la pastille de la session reprend sa place sous celle du verrouillage
    property bool retourVerrou: false
    function verrouiller() {
        if (verrouille || voileVerrou || avantVoile.running)
            return;
        lanceurOuvert = false;
        // Un panneau ouvert se referme D'ABORD (en pastille : le panneau redevient pastille), puis la barre
        // ou la pastille remonte : les deux mouvements mêlés donnaient une boîte qui montait en se déformant (21 déc.).
        if (panneau !== "") {
            avantVoile.interval = pastille ? 400 : Theme.dureeFermer;
            fermer();
            avantVoile.restart();
        } else {
            lancerVoile();
        }
    }
    function lancerVoile() {
        voileVerrou = true;
        attenteVerrou.restart();
    }
    onVerrouilleChanged: {
        voileVerrou = verrouille;
        retourVerrou = false;
    }
    // Sous-page du centre de contrôle : "" | "wifi" | "bluetooth" | "energie" | "son" | "antiveille" | "eteindre"
    property string page: ""
    onPanneauChanged: {
        page = "";
        if (panneau !== "")
            pageQuittee = panneau;
        else
            fermeA = Date.now();
    }
    // Dernière page de la pastille et heure de sa fermeture (règle des 30 s de pageAuto)
    property string pageQuittee: ""
    property real fermeA: 0

    // Page de la pastille à l'ouverture (20 déc.) : urgence → Notifications ; nouvelles depuis la dernière ouverture → Notifications ;
    // un morceau en lecture → Lecture ; rouverte dans les 30 s → la dernière page vue ; sinon Réglages.
    // Les non lues déjà vues ne comptent pas, sinon on retomberait toujours sur Notifications.
    function pageAuto() {
        if (Energie.critique || Notifs.liste.some(n => Notifs.critique(n)) || Notifs.point)
            return "notifs";
        if (Media.actif?.isPlaying)
            return "lecture";
        if (Date.now() - fermeA < 30000 && (pageQuittee !== "lecture" || Media.actif))
            return pageQuittee || "centre";
        return "centre";
    }
    // Mode plein écran (Super+Z) : ni barre ni pastille ; elles reviennent au bord haut de l'écran. Non persisté.
    property bool pleinEcran: false

    readonly property bool pastille: Config.barre === "pastille"

    // Panneau ouvert au survol : il se referme quand la souris s'en va (ouvert au clic ou par IPC, il reste)
    property bool parSurvol: false

    // Clic sur une zone : ouvert au survol, le panneau reste (il ne se ferme plus à la sortie) ; ouvert au clic, il se ferme
    function basculer(nom, ecran) {
        if (panneau === nom && ecranPanneau === ecran && parSurvol)
            parSurvol = false;
        else if (panneau === nom && ecranPanneau === ecran)
            fermer();
        else
            ouvrir(nom, ecran);
    }

    function ouvrir(nom, ecran, survol) {
        lanceurOuvert = false;
        glyphes = "";
        parSurvol = survol === true;
        ecranPanneau = ecran;
        panneau = nom;
    }

    function fermer() {
        panneau = "";
        parSurvol = false;
    }

    // Échap : d'abord la sous-page, puis le panneau
    function retour() {
        if (page !== "")
            page = "";
        else
            fermer();
    }

    // Bascule barre ↔ pastille : un panneau ouvert se ferme d'abord, puis la barre change.
    function basculerBarre() {
        if (panneau !== "") {
            fermer();
            apresFermeture.restart();
        } else {
            changerBarre();
        }
    }
    function changerBarre() {
        Config.barre = pastille ? "complete" : "pastille";
    }
    Timer {
        id: avantVoile
        onTriggered: root.lancerVoile()
    }
    Timer {
        id: attenteVerrou
        interval: Theme.dureeOuvrir + 50
        onTriggered: root.verrouille = true
    }

    Timer {
        id: apresFermeture
        interval: Theme.dureeFermer
        onTriggered: root.changerBarre()
    }

    // Écran actif (focus du compositeur) ; repli sur le premier écran
    readonly property var ecranActif: Quickshell.screens.find(s => s.name === Compositeur.ecranActif) ?? Quickshell.screens[0] ?? null

    function lancer(commande) {
        Quickshell.execDetached(commande);
    }

    IpcHandler {
        target: "barre"
        function basculer(): void {
            root.basculerBarre();
        }
    }

    IpcHandler {
        target: "pleinecran"
        function basculer(): void {
            root.pleinEcran = !root.pleinEcran;
        }
    }

    IpcHandler {
        target: "parametres"
        function ouvrir(): void {
            root.ouvrirParametres("fond");
        }
    }

    IpcHandler {
        target: "extinction"
        function eteindre(): void {
            root.fermer();
            root.extinction = "eteindre";
        }
        function redemarrer(): void {
            root.fermer();
            root.extinction = "redemarrer";
        }
    }

    IpcHandler {
        target: "panneau"
        function centre(): void {
            root.basculer("centre", Compositeur.ecranActif);
        }
        function notifications(): void {
            root.basculer("notifs", Compositeur.ecranActif);
        }
        function fermer(): void {
            root.fermer();
        }
        // Sous-page du centre de contrôle : wifi, bluetooth, energie, son, antiveille, eteindre
        function page(nom: string): void {
            root.ouvrir("centre", Compositeur.ecranActif);
            root.page = nom;
        }
    }
}
