import qs
import qs.services

// « Suivre le fond d'écran », dans Fond d'écran et dans Couleurs
LigneBascule {
    id: root
    cle: "couleursAuto"
    readonly property bool actif: Config.couleursAuto
    // Le fond a pu changer pendant qu'elles ne le suivaient pas
    onActifChanged: Fonds.recolorer()
}
