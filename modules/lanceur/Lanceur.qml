import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Lanceur (Super+D) : panneau centré 720 × 660, champ 64 px.
// Champ vide : la grille des applis (celles du dock, les plus utilisées, puis toutes), avec des catégories ; ou le champ seul (paramètres).
// Avec une requête : Applications, Fichiers et les sources de services/Sources.qml, ligne active en accent.
PanelWindow {
    id: fenetre

    readonly property bool ouvert: Etat.lanceurOuvert

    screen: Etat.ecranActif
    visible: ouvert || panneau.opacity > 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-hyprland-lanceur"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOuvertChanged: {
        if (ouvert) {
            Fonds.actualiser();
            champ.text = "";
            categorie = "";
            choix = 0;
            souris = null;
            champ.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "lanceur"
        function basculer(): void {
            Etat.fermer();
            Etat.glyphes = "";
            Etat.lanceurOuvert = !Etat.lanceurOuvert;
        }
    }

    function fermer() {
        Etat.lanceurOuvert = false;
    }

    // Sans accents ni majuscules
    function plat(s) {
        return (s ?? "").toLowerCase().replace(/œ/g, "oe").normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // ---- Grille ----
    // Grille éteinte et rien de tapé : le champ seul
    readonly property bool vide: requete === "" && !Config.lanceurGrille
    readonly property bool accueil: requete === "" && Config.lanceurGrille
    // Catégories des fichiers .desktop regroupées en six rubriques
    readonly property var rubriques: [
        { id: "net", nom: Langue.tr("Internet"), de: ["Network"] },
        { id: "bur", nom: Langue.tr("Bureautique"), de: ["Office"] },
        { id: "img", nom: Langue.tr("Création"), de: ["Graphics"] },
        { id: "med", nom: Langue.tr("Multimédia"), de: ["AudioVideo", "Audio", "Video"] },
        { id: "dev", nom: Langue.tr("Développement"), de: ["Development"] },
        { id: "sys", nom: Langue.tr("Système"), de: ["System", "Settings"] }
    ]
    // La première catégorie connue de l'appli ; les utilitaires sans autre catégorie vont dans Système
    function rubriqueDe(e) {
        for (const c of e.categories) {
            const r = rubriques.find(r => r.de.includes(c));
            if (r)
                return r;
        }
        return e.categories.includes("Utility") ? rubriques[5] : null;
    }
    // Quickshell relit les .desktop appli par appli : on attend la fin, et la grille garde sa place
    readonly property var brutes: DesktopEntries.applications.values
    property var toutes: []
    onBrutesChanged: relecture.restart()
    Component.onCompleted: relire()
    Timer {
        id: relecture
        interval: 200
        onTriggered: fenetre.relire()
    }
    function relire() {
        const y = grille.contentY;
        toutes = brutes.filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name));
        grille.forceLayout();
        grille.contentY = y;
    }
    readonly property var chips: [{ id: "", nom: Langue.tr("Tout") }].concat(rubriques.filter(r => toutes.some(e => rubriqueDe(e) === r)))
    property string categorie: ""
    onCategorieChanged: choix = 0
    function changerCategorie(sens) {
        const i = chips.findIndex(c => c.id === categorie);
        categorie = chips[(i + sens + chips.length) % chips.length].id;
    }

    readonly property var groupes: {
        if (!accueil)
            return [];
        if (categorie !== "")
            return [{ nom: chips.find(c => c.id === categorie)?.nom ?? "", applis: toutes.filter(e => rubriqueDe(e)?.id === categorie) }];
        const r = [];
        const dock = Config.lanceurDock ? Dock.epingles.map(id => toutes.find(e => e.id === id)).filter(e => e) : [];
        if (dock.length)
            r.push({ nom: Langue.tr("Dans le dock"), applis: dock });
        // Celles du dock sont déjà juste au-dessus : on montre les suivantes
        const souvent = Config.lanceurSouvent ? toutes.filter(e => Dock.usages[e.id] > 0 && !dock.includes(e)).sort((a, b) => Dock.usages[b.id] - Dock.usages[a.id]).slice(0, colonnes) : [];
        if (souvent.length)
            r.push({ nom: Langue.tr("Souvent utilisées"), applis: souvent });
        r.push({ nom: Langue.tr("Toutes les applications"), applis: toutes });
        return r;
    }
    readonly property int colonnes: 6
    // Ce que la liste affiche : un titre, ou une rangée de 6 applis (debut = rang de la première)
    readonly property var rangees: {
        const r = [];
        let n = 0;
        for (const g of groupes) {
            r.push({ titre: g.nom, applis: [], debut: -1 });
            for (let j = 0; j < g.applis.length; j += colonnes)
                r.push({ titre: "", applis: g.applis.slice(j, j + colonnes), debut: n + j });
            n += g.applis.length;
        }
        return r;
    }
    // Haut et bas suivent les rangées affichées, même quand une rubrique finit par une rangée incomplète
    function vertical(sens) {
        if (!accueil) {
            choix = Math.max(0, Math.min(elements.length - 1, choix + sens));
            return;
        }
        const l = rangees.filter(r => r.debut >= 0);
        const i = l.findIndex(r => choix >= r.debut && choix < r.debut + r.applis.length);
        const v = l[i + sens];
        if (v)
            choix = v.debut + Math.min(choix - l[i].debut, v.applis.length - 1);
        montrer();
    }
    function horizontal(sens) {
        choix = Math.max(0, Math.min(elements.length - 1, choix + sens));
        montrer();
    }
    function montrer() {
        const i = rangees.findIndex(r => r.debut >= 0 && choix >= r.debut && choix < r.debut + r.applis.length);
        i <= 1 ? grille.positionViewAtBeginning() : grille.positionViewAtIndex(i, ListView.Contain);
    }

    // La souris ne choisit que si elle bouge vraiment (pas à l'ouverture, ni quand la liste défile sous elle)
    property var souris: null
    function survoler(item, sx, sy, i) {
        const p = item.mapToItem(null, sx, sy);
        if (souris && Math.abs(p.x - souris.x) + Math.abs(p.y - souris.y) > 1)
            choix = i;
        souris = p;
    }

    // ---- Recherche ----
    readonly property string requete: champ.text.trim().toLowerCase()

    readonly property var applis: {
        const q = plat(requete);
        if (q === "" || Sources.commande)
            return [];
        const r = [];
        for (const e of toutes) {
            const nom = plat(e.name);
            let score = nom.startsWith(q) ? 3 : nom.includes(q) ? 2 : 0;
            if (score === 0 && [e.genericName, e.comment].concat(e.keywords).some(c => plat(c).includes(q)))
                score = 1;
            if (score > 0)
                r.push({ entree: e, score: score });
        }
        return r.sort((a, b) => b.score - a.score).slice(0, 8).map(x => x.entree);
    }
    property var fichiers: []

    // Liste à plat pour le clavier : [{ type, rubrique, titre… }] (voir modules/lanceur/sources/Source.qml)
    readonly property var resultats: Sources.resultats(Sources.avant).concat(
        applis.map(e => ({ type: "appli", rubrique: Langue.tr("Applications"), entree: e, titre: e.name, icone: e.icon || "application-x-executable",
            sousTitre: [rubriqueDe(e)?.nom || e.genericName || e.comment, Dock.estEpingle(e.id) ? Langue.tr("Dans le dock") : ""].filter(t => t).join(" · ") })),
        Sources.resultats(Sources.milieu),
        fichiers.map(f => ({ type: "fichier", rubrique: Langue.tr("Fichiers"), titre: f.nom, sousTitre: f.dossier, icone: f.icone, tailleIcone: 24, action: () => Quickshell.execDetached(["xdg-open", f.chemin]) })),
        Sources.resultats(Sources.apres))
    readonly property var elements: accueil ? [].concat(...groupes.map(g => g.applis)).map(e => ({ type: "appli", entree: e })) : resultats
    property int choix: 0
    readonly property bool surFond: !!elements[choix]?.fond
    // Ctrl+D : épingle au dock (ou en retire) l'appli choisie ; le lanceur reste ouvert et la garde choisie
    readonly property var appliActive: elements[choix]?.type === "appli" ? elements[choix].entree : null
    function epingler() {
        const id = appliActive.id;
        Dock.basculerEpingle(id);
        choix = Math.max(0, elements.map(r => r.entree?.id).lastIndexOf(id));
        if (accueil)
            montrer();
    }

    // Ctrl+W : la ligne Wallpaper active devient le fond d'écran ; le lanceur reste ouvert pour comparer
    function appliquerFond() {
        if (surFond)
            Fonds.choisir(elements[choix].fond);
    }

    function ouvrir(r) {
        if (!r)
            return;
        // D'abord : l'action peut ouvrir la pastille, les paramètres ou la capture
        fermer();
        if (r.type === "appli")
            Dock.lancer(r.entree);
        else
            r.action();
    }

    Timer {
        id: attente
        interval: 150
        onTriggered: {
            recherche.running = false;
            if (fenetre.requete.length >= 2 && Config.chercherFichiers && !Sources.commande) {
                recherche.command = ["sh", "-c", "timeout 5 find \"$HOME\" -maxdepth 5 -path '*/.*' -prune -o -iname \"*$1*\" -printf '%y\\t%p\\n' 2>/dev/null | head -n 30", "sh", fenetre.requete];
                recherche.running = true;
            } else {
                fenetre.fichiers = [];
            }
        }
    }
    onRequeteChanged: {
        choix = 0;
        attente.restart();
    }

    Process {
        id: recherche
        stdout: StdioCollector {
            onStreamFinished: {
                fenetre.fichiers = text.split("\n").filter(l => l).map(l => {
                    const [type, chemin] = l.split("\t");
                    return fenetre.decrire(chemin, type);
                });
            }
        }
    }

    function decrire(chemin, type) {
        const i = chemin.lastIndexOf("/");
        return {
            chemin: chemin,
            nom: chemin.slice(i + 1),
            dossier: chemin.slice(0, i).replace(Quickshell.env("HOME"), "~"),
            icone: type === "d" ? "folder" : fenetre.iconeFichier(chemin)
        };
    }

    function iconeFichier(chemin) {
        const ext = chemin.slice(chemin.lastIndexOf(".") + 1).toLowerCase();
        if (["png", "jpg", "jpeg", "gif", "webp", "svg", "avif"].includes(ext))
            return "image-x-generic";
        if (["mp3", "flac", "ogg", "opus", "wav"].includes(ext))
            return "audio-x-generic";
        if (["mp4", "mkv", "webm", "mov"].includes(ext))
            return "video-x-generic";
        if (ext === "pdf")
            return "application-pdf";
        if (ext === "md")
            return "text-markdown";
        if (["zip", "gz", "xz", "zst", "tar", "7z"].includes(ext))
            return "package-x-generic";
        return "text-x-generic";
    }

    // ---- Interface ----
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35)
        opacity: panneau.opacity
    }
    MouseArea {
        anchors.fill: parent
        onClicked: fenetre.fermer()
    }

    Panneau {
        id: panneau
        readonly property int hauteurMax: Math.min(660, fenetre.height - 2 * Theme.espace.xl)
        // Une hauteur fixe : le champ ne bouge pas quand on tape
        readonly property int hauteurContenu: hauteurMax - 64 - 1 - pied.height
        ouvert: fenetre.ouvert
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - hauteurMax) / 2)

        Column {
            width: Math.min(720, fenetre.width - 2 * Theme.espace.xl)

            // Champ 64 px
            Item {
                width: parent.width
                height: 64
                Icone {
                    id: loupe
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    nom: "chercher"
                    taille: 18
                    couleur: Theme.texteSecondaire
                }
                BoutonRond {
                    id: reglages
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    focusPolicy: Qt.NoFocus
                    fond: "transparent"
                    couleur: Theme.texteSecondaire
                    icone: "parametres"
                    Accessible.name: Langue.tr("Réglages du lanceur")
                    onClicked: Etat.ouvrirParametres("lanceur")
                }
                T.TextField {
                    id: champ
                    anchors.left: loupe.right
                    anchors.leftMargin: 16
                    anchors.right: reglages.left
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    height: 40
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.texte
                    placeholderText: Config.chercherFichiers ? Langue.tr("Rechercher une application ou un fichier") : Langue.tr("Rechercher une application")
                    placeholderTextColor: Theme.texteDiscret
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.surAccent
                    font.family: Theme.police
                    font.pixelSize: Theme.taille.dialogue
                    Keys.onEscapePressed: text !== "" ? clear() : fenetre.fermer()
                    onTextChanged: Sources.texte = text
                    Keys.onPressed: evenement => {
                        if ((evenement.key === Qt.Key_Return || evenement.key === Qt.Key_Enter) && (evenement.modifiers & Qt.ControlModifier)) {
                            fenetre.ouvrir(Sources.web.resultats[0]);
                            evenement.accepted = true;
                        } else if (evenement.key === Qt.Key_W && (evenement.modifiers & Qt.ControlModifier) && fenetre.surFond) {
                            fenetre.appliquerFond();
                            evenement.accepted = true;
                        } else if (evenement.key === Qt.Key_D && (evenement.modifiers & Qt.ControlModifier) && fenetre.appliActive) {
                            fenetre.epingler();
                            evenement.accepted = true;
                        } else if (fenetre.accueil && (evenement.key === Qt.Key_Left || evenement.key === Qt.Key_Right)) {
                            fenetre.horizontal(evenement.key === Qt.Key_Right ? 1 : -1);
                            evenement.accepted = true;
                        }
                    }
                    Keys.onDownPressed: fenetre.vertical(1)
                    Keys.onUpPressed: fenetre.vertical(-1)
                    Keys.onTabPressed: fenetre.accueil ? fenetre.changerCategorie(1) : fenetre.vertical(1)
                    Keys.onBacktabPressed: fenetre.accueil ? fenetre.changerCategorie(-1) : fenetre.vertical(-1)
                    onAccepted: fenetre.ouvrir(fenetre.elements[fenetre.choix])

                    // Les gabarits (Templates) ne dessinent pas le texte indicatif
                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: champ.text === "" && champ.preeditText === ""
                        text: champ.placeholderText
                        color: champ.placeholderTextColor
                        font: champ.font
                    }
                }
            }

            // Catégories
            Row {
                id: rangeeChips
                visible: fenetre.accueil && Config.lanceurCategories
                leftPadding: 24
                bottomPadding: 16
                spacing: 8
                Repeater {
                    model: fenetre.chips
                    Bouton {
                        required property var modelData
                        readonly property bool choisie: fenetre.categorie === modelData.id
                        height: 30
                        leftPadding: 13
                        rightPadding: 13
                        focusPolicy: Qt.NoFocus
                        fond: choisie ? Theme.accent : Theme.bouton
                        Accessible.name: modelData.nom
                        onClicked: fenetre.categorie = modelData.id
                        contentItem: Texte {
                            text: modelData.nom
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                            color: parent.choisie ? Theme.surAccent : Theme.texte
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }
            Rectangle {
                visible: !fenetre.vide
                width: parent.width
                height: 1
                color: Theme.separateur
            }

            // Grille des applis
            ListView {
                id: grille
                visible: fenetre.accueil
                // La marge droite de 18 px contient la barre de défilement
                x: 18
                width: parent.width - 20
                readonly property int largeurRangee: width - 16
                height: panneau.hauteurContenu - (rangeeChips.visible ? rangeeChips.height : 0)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                topMargin: 12
                bottomMargin: 4
                model: fenetre.rangees
                // Sinon la liste revient à la première rangée dès que sa hauteur est réestimée
                currentIndex: -1
                T.ScrollBar.vertical: BarreDefilement {}
                delegate: Item {
                    id: rangee
                    required property var modelData
                    required property int index
                    readonly property bool derniere: (fenetre.rangees[index + 1]?.debut ?? -1) < 0
                    width: grille.largeurRangee
                    height: modelData.debut < 0 ? 26 : cases.height + (derniere ? 12 : 4)
                    Texte {
                        visible: rangee.modelData.debut < 0
                        x: 6
                        y: 4
                        text: rangee.modelData.titre
                        font.pixelSize: Theme.taille.secondaire
                        font.weight: Theme.poidsFort
                        color: Theme.texteSecondaire
                    }
                    Row {
                        id: cases
                        spacing: 4
                        Repeater {
                            model: rangee.modelData.applis
                            CaseAppli {
                                id: caseAppli
                                required property var modelData
                                required property int index
                                readonly property int rang: rangee.modelData.debut + index
                                width: (grille.largeurRangee - 4 * (fenetre.colonnes - 1)) / fenetre.colonnes
                                entree: modelData
                                tailleIcone: Config.lanceurTaille
                                actif: rang === fenetre.choix
                                onSurvole: (sx, sy) => fenetre.survoler(caseAppli, sx, sy, rang)
                                onClicked: fenetre.ouvrir({ type: "appli", entree: modelData })
                            }
                        }
                    }
                }
            }

            // Résultats
            Item {
                visible: fenetre.requete !== ""
                width: parent.width
                height: panneau.hauteurContenu
                ListView {
                    id: liste
                    x: 8
                    width: parent.width - 16
                    height: parent.height
                    topMargin: 8
                    bottomMargin: 8
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: fenetre.resultats
                    currentIndex: fenetre.choix
                    highlightMoveDuration: 0
                    T.ScrollBar.vertical: BarreDefilement {}
                    delegate: Column {
                        id: ligne
                        required property var modelData
                        required property int index
                        width: liste.width - 10
                        // En-tête de groupe au premier résultat de chaque type
                        Texte {
                            visible: ligne.index === 0 || fenetre.resultats[ligne.index - 1].type !== ligne.modelData.type
                            x: 16
                            height: visible ? 32 : 0
                            verticalAlignment: Text.AlignBottom
                            bottomPadding: 6
                            text: ligne.modelData.rubrique
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                            color: Theme.texteSecondaire
                        }
                        LigneResultat {
                            id: resultat
                            readonly property var r: ligne.modelData
                            width: parent.width
                            actif: ligne.index === fenetre.choix
                            icone: r.icone ?? ""
                            miniature: r.miniature ?? ""
                            symbole: r.symbole ?? ""
                            tailleIcone: r.tailleIcone ?? 32
                            titre: r.titre
                            role: r.role ?? Langue.tr("Ouvrir")
                            sousTitre: r.sousTitre ?? ""
                            onClicked: fenetre.ouvrir(r)
                            onSurvole: (sx, sy) => fenetre.survoler(resultat, sx, sy, ligne.index)
                        }
                    }
                    Texte {
                        visible: liste.count === 0 && !recherche.running && !attente.running
                        y: 64
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Langue.tr("Aucun résultat pour « %1 »", champ.text.trim())
                        color: Theme.texteDiscret
                    }
                }
            }

            // Aide clavier en pied
            Item {
                id: pied
                visible: !fenetre.vide
                width: parent.width
                height: 40
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.separateur
                }
                Row {
                    x: 24
                    height: parent.height
                    spacing: 20
                    Aide {
                        touche: "↵"
                        role: fenetre.elements[fenetre.choix]?.role ?? Langue.tr("Ouvrir")
                    }
                    Aide {
                        visible: Sources.web.resultats.length > 0
                        touche: "Ctrl ↵"
                        role: Langue.tr("Chercher sur %1", Sources.web.moteur)
                    }
                    Aide {
                        visible: fenetre.accueil && Config.lanceurCategories
                        touche: "Tab"
                        role: Langue.tr("Catégorie suivante")
                    }
                    Aide {
                        visible: !!fenetre.appliActive
                        touche: "Ctrl D"
                        role: Dock.estEpingle(fenetre.appliActive?.id) ? Langue.tr("Retirer du dock") : Langue.tr("Épingler au dock")
                    }
                    Aide {
                        visible: fenetre.surFond
                        touche: "Ctrl W"
                        role: Langue.tr("Définir comme fond d’écran")
                    }
                }
                Aide {
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    height: parent.height
                    touche: Langue.tr("Échap")
                    role: champ.text !== "" ? Langue.tr("Effacer") : Langue.tr("Fermer")
                }
            }
        }
    }

    component Aide: Row {
        property string touche
        property string role
        height: parent.height
        spacing: 5
        Texte {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.touche
            font.pixelSize: Theme.taille.secondaire
            font.weight: Theme.poidsFort
        }
        Texte {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.role
            font.pixelSize: Theme.taille.secondaire
            color: Theme.texteSecondaire
        }
    }
}
