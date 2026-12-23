import qs.services

// « :coeur » : les émojis du panneau Super+V
Source {
    cle: "chercherEmojis"
    nom: "Émojis"
    description: ":coeur, puis ↵ l’insère dans la fenêtre"
    onTexteChanged: if (texte !== "") Glyphes.charger()
    resultats: q === "" ? [] : Glyphes.emojis.filter(x => x.m.includes(q)).slice(0, 12).map(x => ({ titre: x.n, glyphe: Glyphes.glyphe(x), role: "Insérer", action: () => Glyphes.inserer(x) }))
}
