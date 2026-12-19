import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Lanceur (Super+D) : panneau centré 640 px, champ 64 px.
// Champ vide : seulement le champ. Avec une requête : Applications puis Fichiers, ligne active en accent ;
// « fond d'écran » ou « wallpaper » ajoute la rubrique Wallpaper (tout le dossier), Ctrl+W en fait le fond d'écran.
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
            champ.text = "";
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

    readonly property var fonds: Fonds.demande(champ.text) ? Fonds.images : []

    // Liste à plat pour le clavier : [{ type, ... }]
    readonly property var resultats: applis.map(e => ({ type: "appli", entree: e })).concat(fichiers.map(f => ({ type: "fichier", fichier: f })), fonds.map(c => ({ type: "fond", fichier: fenetre.decrire(c, "f") })))
    property int choix: 0
    onResultatsChanged: choix = 0
    readonly property bool surFond: resultats[choix]?.type === "fond"
    // Ctrl+D : épingle au dock (ou en retire) l'appli active ; le lanceur reste ouvert
    readonly property var appliActive: resultats[choix]?.type === "appli" ? resultats[choix].entree : null

    // Ctrl+W : la ligne Wallpaper active devient le fond d'écran ; le lanceur reste ouvert pour comparer
    function appliquerFond() {
        if (surFond)
            Fonds.choisir(resultats[choix].fichier.chemin);
    }

    function ouvrir(r) {
        if (!r)
            return;
        if (r.type === "appli") {
            Dock.lancer(r.entree);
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
                    Keys.onPressed: evenement => {
                        if (evenement.key === Qt.Key_W && (evenement.modifiers & Qt.ControlModifier) && fenetre.surFond) {
                            fenetre.appliquerFond();
                            evenement.accepted = true;
                        } else if (evenement.key === Qt.Key_D && (evenement.modifiers & Qt.ControlModifier) && fenetre.appliActive) {
                            Dock.basculerEpingle(fenetre.appliActive.id);
                            evenement.accepted = true;
                        }
                    }
                    Keys.onDownPressed: fenetre.choix = Math.min(fenetre.choix + 1, fenetre.resultats.length - 1)
                    Keys.onUpPressed: fenetre.choix = Math.max(fenetre.choix - 1, 0)
                    Keys.onTabPressed: fenetre.choix = Math.min(fenetre.choix + 1, fenetre.resultats.length - 1)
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
                            visible: ligne.index === 0 || fenetre.resultats[ligne.index - 1].type !== ligne.modelData.type
                            x: 14
                            height: visible ? 30 : 0
                            verticalAlignment: Text.AlignBottom
                            bottomPadding: 6
                            text: ({ appli: "Applications", fichier: "Fichiers", fond: "Wallpaper" })[ligne.modelData.type]
                            font.pixelSize: Theme.taille.secondaire
                            font.weight: Theme.poidsFort
                            color: Theme.texteSecondaire
                        }
                        LigneResultat {
                            readonly property var r: ligne.modelData
                            width: parent.width
                            actif: ligne.index === fenetre.choix
                            // Wallpaper : une miniature de l'image à la place de l'icône
                            icone: r.type === "appli" ? (r.entree.icon || "application-x-executable") : r.fichier.icone
                            miniature: r.type === "fond" ? r.fichier.chemin : ""
                            tailleIcone: r.type === "appli" ? 32 : 24
                            titre: r.type === "appli" ? r.entree.name : r.fichier.nom
                            sousTitre: r.type === "appli" ? (r.entree.genericName || r.entree.comment) : r.type === "fond" && r.fichier.chemin === Fonds.actuel ? "Fond d'écran actuel" : r.fichier.dossier
                            epingle: r.type === "appli" && Dock.estEpingle(r.entree.id)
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
            Row {
                visible: fenetre.requete !== ""
                height: visible ? 40 : 0
                leftPadding: 22
                spacing: 18
                Repeater {
                    model: [["↑↓", "Naviguer"], ["↵", "Ouvrir"], ["Échap", "Fermer"]].concat(fenetre.surFond ? [["Ctrl+W", "Définir comme fond d'écran"]] : []).concat(fenetre.appliActive ? [["Ctrl+D", Dock.estEpingle(fenetre.appliActive.id) ? "Retirer du dock" : "Épingler au dock"]] : [])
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
        }
    }
}
