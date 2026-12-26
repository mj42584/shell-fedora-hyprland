import Quickshell
import qs

// « > htop » : lance la commande dans un terminal, qui reste ouvert ensuite
Source {
    cle: "chercherCommandes"
    nom: Langue.tr("Commandes")
    description: Langue.tr("> htop l’ouvre dans un terminal")
    resultats: texte === "" ? [] : [{ titre: texte, sousTitre: Langue.tr("Dans un terminal"), symbole: "utilities-terminal", role: Langue.tr("Lancer"),
        action: () => Quickshell.execDetached(Config.terminal.concat(["sh", "-c", "eval \"$1\"; exec \"${SHELL:-sh}\"", "sh", texte])) }]
}
