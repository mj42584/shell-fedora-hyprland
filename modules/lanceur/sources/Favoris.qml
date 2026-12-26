import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services

// Favoris de Firefox et de Chrome (outils/favoris.py), relus au plus toutes les 10 minutes
Source {
    id: root
    cle: "chercherFavoris"
    nom: Langue.tr("Favoris web")
    description: Langue.tr("Ceux de Firefox et de Chrome")
    property var favoris: []
    property real luA: 0
    onTexteChanged: if (texte !== "" && !lecture.running && Date.now() - luA > 600000) lecture.running = true
    Process {
        id: lecture
        command: ["python3", Quickshell.shellPath("outils/favoris.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.luA = Date.now();
                try {
                    root.favoris = JSON.parse(text);
                } catch (e) {
                    console.warn("outils/favoris.py n'a pas répondu");
                }
            }
        }
    }
    resultats: q.length < 2 ? [] : favoris.filter(f => plat(f.nom).includes(q) || f.url.toLowerCase().includes(q)).slice(0, 5)
        .map(f => ({ titre: f.nom, sousTitre: f.navigateur + " · " + f.url.replace(/^https?:\/\/(www\.)?/, ""), symbole: "user-bookmarks", role: Langue.tr("Ouvrir"), action: () => Compositeur.ouvrirWeb(f.url) }))
}
