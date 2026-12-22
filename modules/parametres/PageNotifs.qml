import qs

// Page « Notifications »
Page {
    Groupe {
        LigneBascule {
            premiere: true
            cle: "nePasDeranger"
            titre: "Ne pas déranger"
            sousTitre: "Les urgentes passent quand même"
        }
        LigneReglette {
            cle: "dureeBulles"
            titre: "Durée d’affichage"
            sousTitre: "Une urgente reste jusqu’à sa fermeture"
            min: 2
            max: 15
            unite: "s"
        }
        LigneSegments {
            cle: "positionBulles"
            titre: "Position"
            choix: [{ id: "pastille", nom: "Sous la pastille" }, { id: "droite", nom: "À droite" }]
        }
    }
}
