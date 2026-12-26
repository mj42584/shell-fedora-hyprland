import qs.services

// Les pages des paramètres du shell, et les sous-pages de la pastille
Source {
    cle: "chercherParametres"
    nom: "Paramètres"
    description: "« dock » ou « wifi » ouvre la bonne page"
    readonly property var pages: [
        { id: "fond", titre: "Fond d’écran", mots: ["wallpaper", "image"], symbole: "preferences-desktop-wallpaper" },
        { id: "couleurs", titre: "Couleurs", mots: ["accent", "theme", "palette", "clair", "sombre", "mixte"], symbole: "applications-graphics" },
        { id: "icones", titre: "Icônes et curseur", mots: ["theme", "souris", "pointeur", "papirus"], symbole: "souris" },
        { id: "pastille", titre: "Pastille", mots: ["survol", "plein ecran", "barre"], symbole: "list-remove" },
        { id: "dock", titre: "Dock", mots: ["epingler"], symbole: "view-app-grid" },
        { id: "lanceur", titre: "Lanceur", mots: ["recherche", "grille"], symbole: "chercher" },
        { id: "notifs", titre: "Notifications", mots: ["bulles"], symbole: "notifications" },
        { id: "reseau", titre: "Réseau", mots: ["wifi", "ethernet", "internet", "oublier", "masque"], symbole: "wifi" },
        { id: "verrou", titre: "Verrouillage et veille", mots: ["inactivite"], symbole: "cadenas" },
        { id: "connexion", titre: "Écran de connexion", mots: ["session", "photo", "greeter"], symbole: "utilisateur" },
        { id: "defauts", titre: "Logiciels par défaut", mots: ["applications", "navigateur", "courriel", "terminal", "ouvrir avec"], symbole: "preferences-desktop-default-applications" },
        { id: "raccourcis", titre: "Raccourcis", mots: ["clavier", "touches"], symbole: "input-keyboard" },
        { id: "maj", titre: "Mises à jour", mots: ["update"], symbole: "software-update-available" }
    ].map(p => Object.assign({ sousTitre: "Paramètres du shell", role: "Ouvrir", action: () => Etat.ouvrirParametres(p.id) }, p))
    readonly property var rapides: [
        { id: "wifi", titre: "Wi-Fi", mots: ["wifi", "reseau", "internet"], symbole: "wifi" },
        { id: "bluetooth", titre: "Bluetooth", symbole: "bluetooth" },
        { id: "son", titre: "Sortie son", mots: ["audio", "casque", "haut-parleurs"], symbole: "haut-parleurs" },
        { id: "energie", titre: "Énergie", mots: ["batterie", "performance", "economie"], symbole: "energie" }
    ].map(p => Object.assign({ sousTitre: "Réglages rapides", role: "Ouvrir", action: () => {
        Etat.ouvrir("centre", Compositeur.ecranActif);
        Etat.page = p.id;
    } }, p))
    resultats: filtrer(rapides.concat(pages))
}
