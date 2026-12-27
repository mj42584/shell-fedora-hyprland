import qs
import qs.services

// Les pages des paramètres du shell, et les sous-pages de la pastille
Source {
    cle: "chercherParametres"
    nom: Langue.tr("Paramètres")
    description: Langue.tr("« dock » ou « wifi » ouvre la bonne page")
    readonly property var pages: [
        { id: "fond", titre: Langue.tr("Fond d’écran"), mots: ["wallpaper", "image"], symbole: "preferences-desktop-wallpaper" },
        { id: "couleurs", titre: Langue.tr("Couleurs"), mots: ["accent", "theme", "palette", "clair", "sombre", "mixte"], symbole: "applications-graphics" },
        { id: "icones", titre: Langue.tr("Icônes et curseur"), mots: ["theme", "souris", "pointeur", "papirus"], symbole: "souris" },
        { id: "pastille", titre: Langue.tr("Pastille"), mots: ["survol", "plein ecran", "barre"], symbole: "list-remove" },
        { id: "dock", titre: Langue.tr("Dock"), mots: ["epingler"], symbole: "view-app-grid" },
        { id: "lanceur", titre: Langue.tr("Lanceur"), mots: ["recherche", "grille"], symbole: "chercher" },
        { id: "notifs", titre: Langue.tr("Notifications"), mots: ["bulles"], symbole: "notifications" },
        { id: "reseau", titre: Langue.tr("Réseau"), mots: ["wifi", "ethernet", "internet", "oublier", "masque"], symbole: "wifi" },
        { id: "verrou", titre: Langue.tr("Verrouillage et veille"), mots: ["inactivite"], symbole: "cadenas" },
        { id: "connexion", titre: Langue.tr("Écran de connexion"), mots: ["session", "photo", "greeter"], symbole: "utilisateur" },
        { id: "langue", titre: Langue.tr("Langue"), mots: ["language", "traduction", "francais", "anglais", "english", "clavier", "keyboard", "disposition", "azerty", "qwerty"], symbole: "preferences-desktop-locale" },
        { id: "defauts", titre: Langue.tr("Logiciels par défaut"), mots: ["applications", "navigateur", "courriel", "terminal", "ouvrir avec"], symbole: "preferences-desktop-default-applications" },
        { id: "raccourcis", titre: Langue.tr("Raccourcis"), mots: ["clavier", "touches"], symbole: "input-keyboard" },
        { id: "maj", titre: Langue.tr("Mises à jour"), mots: ["update"], symbole: "software-update-available" }
    ].map(p => Object.assign({ sousTitre: Langue.tr("Paramètres du shell"), role: Langue.tr("Ouvrir"), action: () => Etat.ouvrirParametres(p.id) }, p))
    readonly property var rapides: [
        { id: "wifi", titre: "Wi-Fi", mots: ["wifi", "reseau", "internet"], symbole: "wifi" },
        { id: "bluetooth", titre: "Bluetooth", symbole: "bluetooth" },
        { id: "son", titre: Langue.tr("Sortie son"), mots: ["audio", "casque", "haut-parleurs"], symbole: "haut-parleurs" },
        { id: "energie", titre: Langue.tr("Énergie"), mots: ["batterie", "performance", "economie"], symbole: "energie" }
    ].map(p => Object.assign({ sousTitre: Langue.tr("Réglages rapides"), role: Langue.tr("Ouvrir"), action: () => {
        Etat.ouvrir("centre", Compositeur.ecranActif);
        Etat.page = p.id;
    } }, p))
    resultats: filtrer(rapides.concat(pages))
}
