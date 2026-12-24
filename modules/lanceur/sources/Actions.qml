import Quickshell
import qs
import qs.services

// Ce que font les boutons de la pastille
Source {
    cle: "chercherActions"
    nom: "Actions du shell"
    description: "Verrouiller, éteindre, ne pas déranger, capture…"
    rubrique: "Actions"
    readonly property var actions: [
        { titre: "Verrouiller", mots: ["lock"], symbole: "verrou", action: () => Etat.verrouiller() },
        { titre: "Mettre en veille", mots: ["suspendre"], symbole: "veille", action: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { titre: "Redémarrer…", mots: ["reboot"], symbole: "redemarrer", action: () => Etat.extinction = "redemarrer" },
        { titre: "Éteindre…", mots: ["arreter", "shutdown"], symbole: "eteindre", action: () => Etat.extinction = "eteindre" },
        { titre: "Se déconnecter…", mots: ["deconnexion", "logout"], symbole: "deconnecter", action: () => Etat.extinction = "deconnecter" },
        { titre: "Ne pas déranger", mots: ["silence"], symbole: "deranger", etat: Notifs.nePasDeranger, action: () => Notifs.basculerNePasDeranger() },
        { titre: "Éclairage nocturne", mots: ["nuit"], symbole: "nuit", etat: Nuit.actif, action: () => Nuit.basculer() },
        { titre: "Style sombre", mots: ["theme"], symbole: "sombre", etat: Theme.styleSombre, action: () => Theme.basculerStyleSombre() },
        { titre: "Anti-veille", mots: ["cafeine", "caffeine"], symbole: "antiveille", etat: AntiVeille.actif, action: () => AntiVeille.basculer() },
        { titre: "Mode avion", symbole: "avion", etat: Reseau.avion, action: () => Reseau.basculerAvion() },
        { titre: "Plein écran", symbole: "view-fullscreen", etat: Etat.pleinEcran, action: () => Etat.basculerPleinEcran() },
        { titre: "Vue d’ensemble", mots: ["fenetres"], symbole: "view-grid", action: () => Hypr.vueEnsemble() }
    ].concat(Etat.enregistrementEcran ? [] : [{ titre: "Capture d’écran", mots: ["screenshot", "enregistrer"], symbole: "capture", action: () => Etat.captureOuverte = true }])
    resultats: filtrer(actions).map(a => Object.assign({ role: a.etat === undefined ? "Lancer" : a.etat ? "Désactiver" : "Activer", sousTitre: a.etat === undefined ? "" : a.etat ? "Activé" : "Désactivé" }, a))
}
