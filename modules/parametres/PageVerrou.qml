import qs

// Page « Verrouillage et veille »
Page {
    Groupe {
        titre: "Inactivité"
        LigneListe {
            premiere: true
            cle: "verrouMinutes"
            titre: "Verrouiller après"
            choix: [2, 5, 10, 30].map(m => ({ id: m, nom: m + " minutes" })).concat([{ id: 0, nom: "Jamais" }])
        }
        LigneListe {
            cle: "ecranMinutes"
            titre: "Éteindre l’écran après"
            choix: [2, 5, 10, 30].map(m => ({ id: m, nom: m + " minutes" })).concat([{ id: 0, nom: "Jamais" }])
        }
        LigneListe {
            cle: "veilleMinutes"
            titre: "Mettre en veille après"
            sousTitre: "L’anti-veille de la pastille suspend les trois"
            choix: [{ id: 15, nom: "15 minutes" }, { id: 30, nom: "30 minutes" }, { id: 60, nom: "1 heure" }, { id: 0, nom: "Jamais" }]
        }
    }
    Groupe {
        titre: "Veille"
        LigneBascule {
            premiere: true
            cle: "verrouAvantVeille"
            titre: "Verrouiller avant la mise en veille"
        }
    }
}
