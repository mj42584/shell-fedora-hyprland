import Quickshell
import qs

// « > htop » : lance la commande dans un terminal, qui reste ouvert ensuite
Source {
    cle: "chercherCommandes"
    nom: "Commandes"
    description: "> htop l’ouvre dans un terminal"
    resultats: texte === "" ? [] : [{ titre: texte, sousTitre: "Dans un terminal", symbole: "utilities-terminal", role: "Lancer",
        action: () => Quickshell.execDetached(Config.terminal.concat(["sh", "-c", "eval \"$1\"; exec \"${SHELL:-sh}\"", "sh", texte])) }]
}
