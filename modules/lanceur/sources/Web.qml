import Quickshell
import qs

// Dernière ligne : la recherche dans le navigateur. Rien n'est envoyé avant ↵.
Source {
    id: root
    cle: "chercherWeb"
    nom: "Recherche web"
    description: "Rien n’est envoyé avant ↵ ou Ctrl+↵"
    // id : l'adresse, où la requête s'ajoute à la fin (`moteurWeb` de config.json, une autre est possible)
    readonly property var moteurs: [
        { id: "https://www.google.com/search?q=", nom: "Google" },
        { id: "https://duckduckgo.com/?q=", nom: "DuckDuckGo" },
        { id: "https://www.bing.com/search?q=", nom: "Bing" },
        { id: "https://www.startpage.com/do/search?q=", nom: "Startpage" }
    ]
    readonly property string moteur: moteurs.find(m => m.id === Config.moteurWeb)?.nom ?? "le web"
    resultats: texte === "" ? [] : [{ titre: "Chercher « " + texte + " » sur " + moteur, symbole: "web-browser", role: "Chercher",
        action: () => Quickshell.execDetached(["xdg-open", Config.moteurWeb + encodeURIComponent(texte)]) }]
}
