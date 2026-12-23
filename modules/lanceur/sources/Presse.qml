import qs.services

// Textes de l'historique du presse-papiers (Super+V)
Source {
    cle: "chercherPresse"
    nom: "Presse-papiers"
    description: "Retrouver un texte copié et le coller"
    readonly property bool assez: q.length >= 3
    onAssezChanged: if (assez) PressePapiers.actualiser()
    resultats: !assez ? [] : PressePapiers.historique.filter(e => !e.image && plat(e.apercu).includes(q)).slice(0, 4)
        .map(e => ({ titre: e.apercu.trim(), symbole: "edit-paste", role: "Coller", action: () => PressePapiers.coller(e) }))
}
