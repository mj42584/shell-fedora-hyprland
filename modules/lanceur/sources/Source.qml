import Quickshell
import qs

// Une source de recherche du lanceur (liste dans services/Sources.qml). Pour en ajouter une : un fichier ici,
// sa ligne dans Sources.liste et son réglage (`cle`) dans Config ; l'interrupteur de la page Lanceur suit.
Scope {
    id: root
    property string cle
    property string nom
    property string description
    property string rubrique: nom       // titre au-dessus de ses résultats
    // Reçu de Sources : ce qui est tapé, sans le préfixe
    property string entree
    readonly property string texte: Config[cle] ? entree.trim() : ""
    // Sans accents ni majuscules
    readonly property string q: plat(texte)
    // [{ titre, sousTitre, icone (thème) | symbole (Icone) | glyphe (texte), role, action }]
    property var resultats: []

    function plat(s) {
        return (s ?? "").toLowerCase().replace(/œ/g, "oe").normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }
    // Entrées dont un des mots-clés commence par ce qui est tapé, ou dont le nom le contient
    function filtrer(entrees) {
        return q.length < 3 ? [] : entrees.filter(e => plat(e.titre).includes(q) || (e.mots ?? []).some(m => m.startsWith(q)));
    }
}
