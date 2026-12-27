import qs

// Page « Verrouillage et veille »
Page {
    Groupe {
        titre: Langue.tr("Inactivité")
        LigneListe {
            premiere: true
            cle: "verrouMinutes"
            titre: Langue.tr("Verrouiller après")
            choix: [2, 5, 10, 30].map(m => ({ id: m, nom: Langue.tr("%1 minutes", m) })).concat([{ id: 0, nom: Langue.tr("Jamais") }])
        }
        LigneListe {
            cle: "ecranMinutes"
            titre: Langue.tr("Éteindre l’écran après")
            choix: [2, 5, 10, 30].map(m => ({ id: m, nom: Langue.tr("%1 minutes", m) })).concat([{ id: 0, nom: Langue.tr("Jamais") }])
        }
        LigneListe {
            cle: "veilleMinutes"
            titre: Langue.tr("Mettre en veille après")
            sousTitre: Langue.tr("L’anti-veille de la pastille suspend les trois")
            choix: [{ id: 15, nom: Langue.tr("%1 minutes", 15) }, { id: 30, nom: Langue.tr("%1 minutes", 30) }, { id: 60, nom: Langue.tr("1 heure") }, { id: 0, nom: Langue.tr("Jamais") }]
        }
    }
    Groupe {
        titre: Langue.tr("Veille")
        LigneBascule {
            premiere: true
            cle: "verrouAvantVeille"
            titre: Langue.tr("Verrouiller avant la mise en veille")
        }
    }
}
