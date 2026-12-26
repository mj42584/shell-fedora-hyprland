import QtQuick
import qs

// Page « Pastille »
Page {
    // Éteindre l'un rallume l'autre : sans survol ni clic, la pastille ne s'ouvrirait plus
    Connections {
        target: Config
        function onSurvolChanged() {
            if (!Config.survol)
                Config.clic = true;
        }
        function onClicChanged() {
            if (!Config.clic)
                Config.survol = true;
        }
    }
    Groupe {
        titre: Langue.tr("Plein écran")
        LigneBascule {
            premiere: true
            cle: "pleinEcran"
            titre: Langue.tr("Plein écran permanent")
            sousTitre: Langue.tr("La pastille reste cachée, les fenêtres prennent tout l’écran. Aussi par Super+Z.")
        }
        LigneSegments {
            cle: "bordHaut"
            titre: Langue.tr("La faire revenir")
            choix: [{ id: true, nom: Langue.tr("Bord du haut") }, { id: false, nom: Langue.tr("Clavier seulement") }]
        }
    }
    Groupe {
        titre: Langue.tr("Ouverture")
        LigneBascule {
            premiere: true
            cle: "survol"
            titre: Langue.tr("Ouvrir au survol")
        }
        LigneReglette {
            visible: Config.survol
            cle: "delaiSurvol"
            titre: Langue.tr("Délai du survol")
            min: 100
            max: 1000
            pas: 50
            unite: "ms"
        }
        LigneBascule {
            cle: "clic"
            titre: Langue.tr("Ouvrir et fermer au clic gauche")
        }
        LigneListe {
            cle: "pageOuverture"
            titre: Langue.tr("Première page affichée")
            sousTitre: Langue.tr("Automatique : ce qui est nouveau d’abord")
            choix: [{ id: "auto", nom: Langue.tr("Automatique") }, { id: "notifs", nom: Langue.tr("Notifications") }, { id: "centre", nom: Langue.tr("Réglages") }, { id: "derniere", nom: Langue.tr("Dernière page vue") }]
        }
    }
}
