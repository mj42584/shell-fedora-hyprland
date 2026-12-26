import qs
import qs.services

// Dernière ligne : la recherche dans le navigateur. Rien n'est envoyé avant ↵.
Source {
    id: root
    cle: "chercherWeb"
    nom: Langue.tr("Recherche web")
    description: Langue.tr("Rien n’est envoyé avant ↵ ou Ctrl+↵")
    // id : l'adresse, où la requête s'ajoute à la fin (`moteurWeb` de config.json, une autre est possible)
    readonly property var moteurs: [
        { id: "https://www.google.com/search?q=", nom: "Google" },
        { id: "https://duckduckgo.com/?q=", nom: "DuckDuckGo" },
        { id: "https://www.bing.com/search?q=", nom: "Bing" },
        { id: "https://www.startpage.com/do/search?q=", nom: "Startpage" }
    ]
    readonly property string moteur: moteurs.find(m => m.id === Config.moteurWeb)?.nom ?? Langue.tr("le web")
    resultats: texte === "" ? [] : [{ titre: Langue.tr("Chercher « %1 » sur %2", texte, moteur), symbole: "web-browser", role: Langue.tr("Chercher"),
        action: () => Compositeur.ouvrirWeb(Config.moteurWeb + encodeURIComponent(texte)) }]
}
