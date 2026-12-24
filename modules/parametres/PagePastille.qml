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
        titre: "Plein écran"
        LigneBascule {
            premiere: true
            cle: "pleinEcran"
            titre: "Plein écran permanent"
            sousTitre: "La pastille reste cachée, les fenêtres prennent tout l’écran. Aussi par Super+Z."
        }
        LigneSegments {
            cle: "bordHaut"
            titre: "La faire revenir"
            choix: [{ id: true, nom: "Bord du haut" }, { id: false, nom: "Clavier seulement" }]
        }
    }
    Groupe {
        titre: "Ouverture"
        LigneBascule {
            premiere: true
            cle: "survol"
            titre: "Ouvrir au survol"
        }
        LigneReglette {
            visible: Config.survol
            cle: "delaiSurvol"
            titre: "Délai du survol"
            min: 100
            max: 1000
            pas: 50
            unite: "ms"
        }
        LigneBascule {
            cle: "clic"
            titre: "Ouvrir et fermer au clic gauche"
        }
        LigneListe {
            cle: "pageOuverture"
            titre: "Première page affichée"
            sousTitre: "Automatique : ce qui est nouveau d’abord"
            choix: [{ id: "auto", nom: "Automatique" }, { id: "notifs", nom: "Notifications" }, { id: "centre", nom: "Réglages" }, { id: "derniere", nom: "Dernière page vue" }]
        }
    }
}
