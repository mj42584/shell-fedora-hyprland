import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.composants
import qs.modules.fond

// Lanceur (Super+D) : panneau centré 640 px, champ 64 px.
// Champ vide : seulement le champ. Avec une requête : Applications puis Fichiers, ligne active en accent.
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
    WlrLayershell.namespace: "shell-fedora-niri-lanceur"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onOuvertChanged: {
        if (ouvert) {
            Fonds.actualiser();
            champ.text = Etat.requeteLanceur;
            Etat.requeteLanceur = "";
            champ.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "lanceur"
        function basculer(): void {
            Etat.fermer();
            Etat.lanceurOuvert = !Etat.lanceurOuvert;
        }
    }
    // Déjà ouvert : Super+Maj+W remplace la requête
    Connections {
        target: Etat
        function onRequeteLanceurChanged() {
            if (fenetre.ouvert && Etat.requeteLanceur !== "") {
                champ.text = Etat.requeteLanceur;
                Etat.requeteLanceur = "";
            }
        }
    }

    function fermer() {
        Etat.lanceurOuvert = false;
    }

    // ---- Recherche ----
    readonly property string requete: champ.text.trim().toLowerCase()

    readonly property var applis: {
        const q = requete;
        if (q === "")
            return [];
        const r = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay)
                continue;
            const nom = e.name.toLowerCase();
            let score = nom.startsWith(q) ? 3 : nom.includes(q) ? 2 : 0;
            if (score === 0 && [e.genericName, e.comment].concat(e.keywords).some(c => (c ?? "").toLowerCase().includes(q)))
                score = 1;
            if (score > 0)
                r.push({ entree: e, score: score });
        }
        return r.sort((a, b) => b.score - a.score || a.entree.name.localeCompare(b.entree.name)).slice(0, 8).map(x => x.entree);
    }
    property var fichiers: []
    // « fond d'écran » : une ligne de vignettes en tête des résultats
    readonly property var fonds: Fonds.chercher(champ.text)
    property int choixFond: 0
    onFondsChanged: choixFond = Math.max(fonds.indexOf(Fonds.actuel), 0)
    readonly property int colonnesFonds: 4

    // Liste à plat pour le clavier : [{ type, ... }]
    // Après les vignettes, une ligne pour ajouter des images au dossier des fonds
    readonly property var resultats: (fonds.length > 0 ? [{ type: "fonds" }, { type: "dossierFonds" }] : []).concat(applis.map(e => ({ type: "appli", entree: e })), fichiers.map(f => ({ type: "fichier", fichier: f })))
    property int choix: 0
    onResultatsChanged: choix = 0
    readonly property bool surFonds: resultats[choix]?.type === "fonds"

    // Dans les vignettes, ←→ changent de fond et ↑↓ de rangée avant de passer aux autres résultats
    function deplacer(pas) {
        if (surFonds) {
            const i = choixFond + pas;
            if (Math.abs(pas) === 1 || (i >= 0 && i < fonds.length)) {
                choixFond = Math.max(0, Math.min(i, fonds.length - 1));
                return;
            }
        }
        choix = Math.max(0, Math.min(choix + Math.sign(pas), resultats.length - 1));
    }

    function ouvrir(r) {
        if (!r)
            return;
        if (r.type === "fonds") {
            // Appliqué tout de suite, le lanceur reste ouvert pour comparer (Échap pour fermer)
            Fonds.choisir(fonds[choixFond]);
            return;
        }
        if (r.type === "dossierFonds") {
            Fonds.ouvrirDossier();
            fermer();
            return;
        }
        if (r.type === "appli") {
            if (r.entree.runInTerminal)
                Quickshell.execDetached({ command: Config.terminal.concat(r.entree.command), workingDirectory: r.entree.workingDirectory || Quickshell.env("HOME") });
            else
                r.entree.execute();
        } else {
            Quickshell.execDetached(["xdg-open", r.fichier.chemin]);
        }
        fermer();
    }

    Timer {
        id: attente
        interval: 150
        onTriggered: {
            recherche.running = false;
            if (fenetre.requete.length >= 2) {
                recherche.command = ["sh", "-c", "find \"$HOME\" -maxdepth 5 -path '*/.*' -prune -o -iname \"*$1*\" -printf '%y\\t%p\\n' 2>/dev/null | head -n 30", "sh", fenetre.requete];
                recherche.running = true;
            } else {
                fenetre.fichiers = [];
            }
        }
    }
    onRequeteChanged: attente.restart()

    Process {
        id: recherche
        stdout: StdioCollector {
            onStreamFinished: {
                const maison = Quickshell.env("HOME");
                fenetre.fichiers = text.split("\n").filter(l => l).map(l => {
                    const [type, chemin] = l.split("\t");
                    const i = chemin.lastIndexOf("/");
                    return {
                        chemin: chemin,
                        nom: chemin.slice(i + 1),
                        dossier: chemin.slice(0, i).replace(maison, "~"),
                        icone: type === "d" ? "folder" : fenetre.iconeFichier(chemin)
                    };
                });
            }
        }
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
    MouseArea {
        anchors.fill: parent
        onClicked: fenetre.fermer()
    }

    Panneau {
        id: panneau
        ouvert: fenetre.ouvert
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.2)

        Column {
            width: 640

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
                T.TextField {
                    id: champ
                    anchors.left: loupe.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    height: 40
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.texte
                    placeholderText: "Rechercher des applications et des fichiers"
                    placeholderTextColor: Theme.texteDiscret
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.surAccent
                    font.family: Theme.police
                    font.pixelSize: 20
                    Keys.onEscapePressed: fenetre.fermer()
                    Keys.onDownPressed: fenetre.deplacer(fenetre.colonnesFonds)
                    Keys.onUpPressed: fenetre.deplacer(-fenetre.colonnesFonds)
                    Keys.onTabPressed: fenetre.choix = Math.min(fenetre.choix + 1, fenetre.resultats.length - 1)
                    // ←→ restent au texte sauf sur les vignettes
                    Keys.onLeftPressed: evenement => {
                        if (fenetre.surFonds)
                            fenetre.deplacer(-1);
                        else
                            evenement.accepted = false;
                    }
                    Keys.onRightPressed: evenement => {
                        if (fenetre.surFonds)
                            fenetre.deplacer(1);
                        else
                            evenement.accepted = false;
                    }
                    onAccepted: fenetre.ouvrir(fenetre.resultats[fenetre.choix])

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

            // Résultats
            Item {
                visible: fenetre.requete !== ""
                width: parent.width
                height: visible ? Math.min(liste.contentHeight + 16, 360) + 1 : 0
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.separateur
                }
                ListView {
                    id: liste
                    y: 9
                    x: 8
                    width: parent.width - 16
                    height: parent.height - 17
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
                            visible: ligne.modelData.type !== "dossierFonds" && (ligne.index === 0 || fenetre.resultats[ligne.index - 1].type !== ligne.modelData.type)
                            x: 14
                            height: visible ? 30 : 0
                            verticalAlignment: Text.AlignBottom
                            bottomPadding: 6
                            text: ({ fonds: "Fonds d'écran", appli: "Applications", fichier: "Fichiers" })[ligne.modelData.type]
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                            color: Theme.texteSecondaire
                        }
                        // Fonds d'écran : vignettes à la forme de l'écran, 4 par rangée
                        Grid {
                            id: vignettes
                            visible: ligne.modelData.type === "fonds"
                            readonly property real largeur: (parent.width - 2 * Theme.espace.s - (fenetre.colonnesFonds - 1) * Theme.espace.s) / fenetre.colonnesFonds
                            x: Theme.espace.s
                            topPadding: Theme.espace.xs
                            bottomPadding: Theme.espace.s
                            columns: fenetre.colonnesFonds
                            spacing: Theme.espace.s
                            Repeater {
                                model: vignettes.visible ? fenetre.fonds : []
                                Vignette {
                                    required property string modelData
                                    required property int index
                                    width: vignettes.largeur
                                    height: Math.round(width * fenetre.height / Math.max(fenetre.width, 1))
                                    image: modelData
                                    // Arrondi concentrique : panneau (20) − marges jusqu'à la vignette (8 + 8)
                                    arrondi: Theme.interieur(Theme.arrondi.panneau, 16)
                                    // Ici l'anneau marque la vignette active au clavier, comme la ligne accent
                                    anneau: fenetre.surFonds && fenetre.choixFond === index
                                    onBouge: {
                                        fenetre.choix = ligne.index;
                                        fenetre.choixFond = index;
                                    }
                                    onClique: {
                                        fenetre.choixFond = index;
                                        fenetre.ouvrir(ligne.modelData);
                                    }
                                }
                            }
                        }
                        LigneResultat {
                            visible: ligne.modelData.type !== "fonds"
                            readonly property var r: ligne.modelData
                            width: parent.width
                            actif: ligne.index === fenetre.choix
                            icone: r.type === "appli" ? (r.entree.icon || "application-x-executable") : r.type === "dossierFonds" ? "folder-pictures" : r.fichier.icone
                            tailleIcone: r.type === "appli" ? 32 : 24
                            titre: r.type === "appli" ? r.entree.name : r.type === "dossierFonds" ? "Ajouter des fonds d'écran…" : r.fichier.nom
                            sousTitre: r.type === "appli" ? (r.entree.genericName || r.entree.comment) : r.type === "dossierFonds" ? Fonds.dossier.replace(Quickshell.env("HOME"), "~") : r.fichier.dossier
                            onClicked: fenetre.ouvrir(r)
                            onSurvole: fenetre.choix = ligne.index
                        }
                    }
                    Texte {
                        visible: liste.count === 0 && !recherche.running && !attente.running
                        x: 14
                        height: 40
                        text: "Aucun résultat"
                        color: Theme.texteDiscret
                    }
                }
            }

            // Aide clavier en pied
            Rectangle {
                visible: fenetre.requete !== ""
                width: parent.width
                height: visible ? 1 : 0
                color: Theme.separateur
            }
            Item {
                visible: fenetre.requete !== ""
                width: parent.width
                height: visible ? 40 : 0
                Row {
                    height: parent.height
                    leftPadding: 22
                    spacing: 18
                    Repeater {
                        model: fenetre.surFonds ? [["←→↑↓", "Naviguer"], ["↵", "Appliquer"], ["Échap", "Fermer"]] : [["↑↓", "Naviguer"], ["↵", "Ouvrir"], ["Échap", "Fermer"]]
                        Row {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Texte {
                                text: modelData[0]
                                font.pixelSize: Theme.taille.secondaire
                                font.weight: Theme.poidsFort
                            }
                            Texte {
                                text: modelData[1]
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }
                }
                Texte {
                    visible: fenetre.surFonds && Config.commandeCouleurs.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Les couleurs suivent le fond"
                    font.pixelSize: Theme.taille.secondaire
                    color: Theme.texteSecondaire
                }
            }
        }
    }
}
