import qs

// Page « Notifications »
Page {
    Groupe {
        LigneBascule {
            premiere: true
            cle: "nePasDeranger"
            titre: Langue.tr("Ne pas déranger")
            sousTitre: Langue.tr("Les urgentes passent quand même")
        }
        LigneReglette {
            cle: "dureeBulles"
            titre: Langue.tr("Durée d’affichage")
            sousTitre: Langue.tr("Une urgente reste jusqu’à sa fermeture")
            min: 2
            max: 15
            unite: "s"
        }
        LigneSegments {
            cle: "positionBulles"
            titre: Langue.tr("Position")
            choix: [{ id: "pastille", nom: Langue.tr("Sous la pastille") }, { id: "droite", nom: Langue.tr("À droite") }]
        }
    }
}
