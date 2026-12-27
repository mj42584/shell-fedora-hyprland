import Quickshell
import qs
import qs.services

// Ce que font les boutons de la pastille
Source {
    cle: "chercherActions"
    nom: Langue.tr("Actions du shell")
    description: Langue.tr("Verrouiller, éteindre, ne pas déranger, capture…")
    rubrique: Langue.tr("Actions")
    readonly property var actions: [
        { titre: Langue.tr("Verrouiller"), mots: ["lock"], symbole: "verrou", action: () => Etat.verrouiller() },
        { titre: Langue.tr("Mettre en veille"), mots: ["suspendre"], symbole: "veille", action: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { titre: Langue.tr("Redémarrer…"), mots: ["reboot"], symbole: "redemarrer", action: () => Etat.extinction = "redemarrer" },
        { titre: Langue.tr("Éteindre…"), mots: ["arreter", "shutdown"], symbole: "eteindre", action: () => Etat.extinction = "eteindre" },
        { titre: Langue.tr("Se déconnecter…"), mots: ["deconnexion", "logout"], symbole: "deconnecter", action: () => Etat.extinction = "deconnecter" },
        { titre: Langue.tr("Ne pas déranger"), mots: ["silence"], symbole: "deranger", etat: Notifs.nePasDeranger, action: () => Notifs.basculerNePasDeranger() },
        { titre: Langue.tr("Éclairage nocturne"), mots: ["nuit"], symbole: "nuit", etat: Nuit.actif, action: () => Nuit.basculer() },
        { titre: Langue.tr("Style sombre"), mots: ["theme"], symbole: "sombre", etat: Theme.styleSombre, action: () => Theme.basculerStyleSombre() },
        { titre: Langue.tr("Anti-veille"), mots: ["cafeine", "caffeine"], symbole: "antiveille", etat: AntiVeille.actif, action: () => AntiVeille.basculer() },
        { titre: Langue.tr("Mode avion"), symbole: "avion", etat: Reseau.avion, action: () => Reseau.basculerAvion() },
        { titre: Langue.tr("Plein écran"), symbole: "view-fullscreen", etat: Etat.pleinEcran, action: () => Etat.basculerPleinEcran() },
        { titre: Langue.tr("Vue d’ensemble"), mots: ["fenetres"], symbole: "view-grid", action: () => Hypr.vueEnsemble() }
    ].concat(Etat.enregistrementEcran ? [] : [{ titre: Langue.tr("Capture d’écran"), mots: ["screenshot", "enregistrer"], symbole: "capture", action: () => Etat.captureOuverte = true }])
    resultats: filtrer(actions).map(a => Object.assign({ role: a.etat === undefined ? Langue.tr("Lancer") : a.etat ? Langue.tr("Désactiver") : Langue.tr("Activer"), sousTitre: a.etat === undefined ? "" : a.etat ? Langue.tr("Activé") : Langue.tr("Désactivé") }, a))
}
