pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Émojis et caractères du panneau Presse-papiers / Émojis / Caractères (Super+V).
// Les données viennent de outils/glyphes.py (paquets unicode-emoji et cldr-emoji-annotation), lues à la première ouverture.
// Récents et ton de peau sont gardés dans ~/.local/state/shell-fedora-hyprland/glyphes.json.
Singleton {
    id: root

    // Catégories, dans l'ordre de outils/glyphes.py ; la première est « Récents ». [icône, nom]
    readonly property var categoriesEmojis: [["🕒", Langue.tr("Récents")], ["😀", Langue.tr("Smileys et émotions")], ["👋", Langue.tr("Personnes et corps")], ["🐻", Langue.tr("Animaux et nature")], ["🍔", Langue.tr("Nourriture et boissons")], ["✈️", Langue.tr("Voyages et lieux")], ["⚽", Langue.tr("Activités")], ["💡", Langue.tr("Objets")], ["🔣", Langue.tr("Symboles")], ["🏳️", Langue.tr("Drapeaux")]]
    readonly property var categoriesCaracteres: [["↺", Langue.tr("Récents")], ["¶", Langue.tr("Ponctuation")], ["€", Langue.tr("Devises")], ["É", Langue.tr("Latin et accents")], ["Ω", Langue.tr("Grec")], ["→", Langue.tr("Flèches")], ["∑", Langue.tr("Maths")], ["½", Langue.tr("Nombres et fractions")], ["■", Langue.tr("Formes")], ["℃", Langue.tr("Technique")]]
    // Ton de peau (0 = jaune, puis 5 tons de clair à foncé), montré sur la main du bouton de ton
    readonly property var mainsTons: ["✋", "✋🏻", "✋🏼", "✋🏽", "✋🏾", "✋🏿"]

    property var emojis: []
    property var caracteres: []
    property string erreur: ""
    property bool charge: false

    readonly property int ton: etat.ton
    readonly property var recentsEmojis: etat.emojis
    readonly property var recentsCaracteres: etat.caracteres

    // Les noms des émojis suivent la langue
    Connections {
        target: Langue
        function onCodeChanged() {
            root.charge = false;
        }
    }
    function charger() {
        if (!charge && !lecture.running)
            lecture.running = true;
    }
    Process {
        id: lecture
        command: ["python3", Quickshell.shellPath("outils/glyphes.py"), "--langue", Langue.code]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.emojis = d.emojis;
                    root.caracteres = d.caracteres;
                    root.erreur = d.erreur ? Langue.tr("%1 introuvable (sudo dnf install unicode-emoji cldr-emoji-annotation)", d.erreur) : "";
                    root.charge = true;
                } catch (e) {
                    root.erreur = Langue.tr("outils/glyphes.py n'a pas répondu (python3 installé ?)");
                }
            }
        }
    }

    // Texte comparé à la recherche : minuscules, sans accents (comme le champ « m » des données)
    function simple(texte) {
        return texte.trim().toLowerCase().replace(/œ/g, "oe").normalize("NFD").replace(/[̀-ͯ]/g, "");
    }

    // Le glyphe à insérer : l'émoji au ton choisi quand il en a, sinon tel quel
    function glyphe(x) {
        return x.c ?? (x.t && ton > 0 ? x.t[ton - 1] : x.e);
    }

    function changerTon() {
        etat.ton = (etat.ton + 1) % 6;
    }

    // Insère dans la fenêtre active. Collé (outils/coller.sh) et non tapé : Chrome et les applis Electron perdent
    // la plupart des émojis tapés par wtype.
    function inserer(x) {
        retenir(x);
        Etat.glyphes = "";
        Quickshell.execDetached(["sh", "-c", "wl-copy -- \"$1\"; exec sh \"$0\"", Quickshell.shellPath("outils/coller.sh"), glyphe(x)]);
    }
    function copier(x) {
        retenir(x);
        Etat.glyphes = "";
        Quickshell.execDetached(["wl-copy", "--", glyphe(x)]);
    }

    function retenir(x) {
        const cle = x.c ? "caracteres" : "emojis";
        const liste = etat[cle].filter(y => (y.c ?? y.e) !== (x.c ?? x.e));
        etat[cle] = [x].concat(liste).slice(0, 32);
    }

    readonly property string dossierEtat: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/shell-fedora-hyprland"
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dossierEtat])

    FileView {
        path: root.dossierEtat + "/glyphes.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: erreur => {
            if (erreur === FileViewError.FileNotFound)
                writeAdapter();
        }
        JsonAdapter {
            id: etat
            property int ton: 0
            property var emojis: []
            property var caracteres: []
        }
    }
}
