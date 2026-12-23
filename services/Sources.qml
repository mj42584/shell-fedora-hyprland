pragma Singleton

import Quickshell
import qs
import qs.modules.lanceur.sources

// Sources de recherche du lanceur, en plus des applications et des fichiers. Chacune a son fichier dans
// modules/lanceur/sources/ et son interrupteur dans les paramètres du lanceur.
Singleton {
    id: root

    // Ce qui est tapé dans le lanceur
    property string texte: ""
    // « > » et « : » ne s'adressent qu'à leur source
    readonly property bool commande: Config.chercherCommandes && texte.startsWith(">")
    readonly property bool emoji: Config.chercherEmojis && texte.startsWith(":")
    readonly property bool prefixee: commande || emoji
    readonly property string libre: prefixee ? "" : texte

    // Au-dessus des applications, entre elles et les fichiers, puis sous les fichiers
    readonly property var avant: [calcul, commandes, emojis]
    readonly property var milieu: [actions, parametres, fenetres, favoris]
    readonly property var apres: [presse, fonds, web]
    // Dans l'ordre des paramètres
    readonly property var liste: [web, favoris, calcul, actions, parametres, fenetres, presse, emojis, commandes, fonds]
    readonly property alias web: web

    function resultats(sources) {
        return [].concat(...sources.map(s => s.resultats.map(r => Object.assign({ type: s.cle, rubrique: s.rubrique }, r))));
    }

    Calcul {
        id: calcul
        entree: root.libre
    }
    Commandes {
        id: commandes
        entree: root.commande ? root.texte.slice(1) : ""
    }
    Emojis {
        id: emojis
        entree: root.emoji ? root.texte.slice(1) : ""
    }
    Actions {
        id: actions
        entree: root.libre
    }
    Parametres {
        id: parametres
        entree: root.libre
    }
    Fenetres {
        id: fenetres
        entree: root.libre
    }
    Favoris {
        id: favoris
        entree: root.libre
    }
    Presse {
        id: presse
        entree: root.libre
    }
    FondsEcran {
        id: fonds
        entree: root.libre
    }
    Web {
        id: web
        entree: root.libre
    }
}
