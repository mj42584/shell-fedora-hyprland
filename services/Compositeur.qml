pragma Singleton

import QtQuick
import Quickshell

// Façade du compositeur (Hyprland, services/Hypr.qml) : le reste du shell ne parle qu'à ce singleton.
Singleton {
    id: root

    readonly property var espaces: Hypr.espaces
    // Nom de la sortie qui a le focus (bulles, OSD, lanceur s'y affichent)
    readonly property string ecranActif: Hypr.ecranActif

    // Disposition clavier abrégée (« FR ») pour l'écran de verrouillage
    readonly property string disposition: {
        const n = Hypr.nomDisposition;
        const codes = { "French": "FR", "English": "EN", "German": "DE", "Spanish": "ES", "Italian": "IT" };
        const k = Object.keys(codes).find(c => n.startsWith(c));
        return k ? codes[k] : n.slice(0, 2).toUpperCase();
    }

    function espacesDe(sortie) {
        return Hypr.espacesDe(sortie);
    }
    // Aucune fenêtre sur l'espace affiché de cet écran (le dock reste alors visible)
    function espaceVide(sortie) {
        const e = espacesDe(sortie).find(e => e.is_active);
        return e ? e.vide : false;
    }
    // Mochi (docs/mochi.md), ses bulles et son menu ne sont pas des fenêtres : ni dock, ni Alt+Tab, ni recherche.
    // Ses autres fenêtres (émotes, Focus…) ont leur propre titre.
    function compagnon(fenetre) {
        return fenetre?.appId === "mochi" && fenetre.title.toLowerCase() === "mochi";
    }
    function activer(fenetre) {
        Hypr.activer(fenetre);
    }
    // Ouvrir une adresse dans le navigateur et y aller
    function ouvrirWeb(url) {
        Hypr.ouvrirWeb(url);
    }
    // Rang d'une fenêtre dans l'ordre d'utilisation d'avant le lancement du shell
    function rangAvant(fenetre) {
        const i = Hypr.historique.indexOf(Hypr.adresse(fenetre));
        return i < 0 ? Hypr.historique.length : i;
    }
    function allumerEcrans(oui) {
        Hypr.allumerEcrans(oui);
    }
    function quitter() {
        Hypr.quitter();
    }
}
