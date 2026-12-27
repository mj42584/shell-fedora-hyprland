pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Langue du shell. Les textes sont écrits en français dans le code : Langue.tr("Fermer").
// Une traduction = un fichier traductions/<langue>.json, { "texte français": "texte traduit" } ; voir traductions/LISEZMOI.md.
// Un texte qui manque est cherché dans la langue sans son pays (pt pour pt_BR), puis en anglais, puis reste en français.
Singleton {
    id: root

    readonly property string systeme: Qt.locale().name
    // Langue voulue : celle des paramètres, sinon celle du système. « C » (aucune langue réglée) : le français du code
    readonly property string voulue: Config.langue || (systeme === "C" ? "fr" : systeme)
    readonly property string base: voulue.split("_")[0]

    // Du moins précis au plus précis
    readonly property var textes: base === "fr" ? ({}) : Object.assign({}, lire(anglais), lire(generale), lire(precise))
    // Langue affichée : sans fichier pour la langue voulue, c'est l'anglais
    readonly property string code: base === "fr" || precise.text() || generale.text() ? voulue : "en"

    // Jours, mois et nombres. Le pays du système est gardé quand il parle la même langue
    readonly property var locale: systeme.split("_")[0] === code.split("_")[0] ? Qt.locale() : Qt.locale(code)

    // %1, %2… dans le texte sont remplacés par les valeurs, dans l'ordre que veut la traduction
    function tr(texte, ...valeurs) {
        const t = textes[texte] || texte;
        return valeurs.length ? t.replace(/%(\d)/g, (m, n) => valeurs[n - 1] ?? m) : t;
    }
    // « décembre 2026 » → « Décembre 2026 »
    function date(d, format) {
        return locale.toString(d, format);
    }
    function dateTitre(d, format) {
        const s = date(d, format);
        return s.charAt(0).toUpperCase() + s.slice(1);
    }
    // 2.5 → « 2,5 » en français
    function nombre(n) {
        return String(n).replace(".", locale.decimalPoint);
    }

    function lire(fichier) {
        const t = fichier.text();
        try {
            const r = t ? JSON.parse(t) : {};
            // Les textes laissés vides sont cherchés dans la langue suivante
            for (const cle in r)
                if (!r[cle])
                    delete r[cle];
            return r;
        } catch (e) {
            console.warn(fichier.path, "illisible :", e);
            return {};
        }
    }

    // blockLoading : pas d'éclair de français au démarrage. watchChanges : le traducteur voit son texte dès qu'il enregistre
    FileView {
        id: anglais
        path: Quickshell.shellPath("traductions/en.json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    FileView {
        id: generale
        path: Quickshell.shellPath("traductions/" + root.base + ".json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    FileView {
        id: precise
        path: Quickshell.shellPath("traductions/" + root.voulue + ".json")
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
}
