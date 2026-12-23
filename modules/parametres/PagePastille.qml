import qs

// Page « Pastille »
Page {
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
        LigneSegments {
            premiere: true
            cle: "survol"
            titre: "Ouvrir la pastille"
            sousTitre: Config.survol ? "Un clic gauche l’ouvre aussi, et la garde ouverte" : ""
            choix: [{ id: true, nom: "Au survol" }, { id: false, nom: "Au clic gauche" }]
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
        LigneListe {
            cle: "pageOuverture"
            titre: "Première page affichée"
            sousTitre: "Automatique : ce qui est nouveau d’abord"
            choix: [{ id: "auto", nom: "Automatique" }, { id: "notifs", nom: "Notifications" }, { id: "centre", nom: "Réglages" }, { id: "derniere", nom: "Dernière page vue" }]
        }
    }
}
