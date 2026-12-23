import QtQuick
import qs
import qs.services

// Page « Lanceur »
Page {
    Groupe {
        titre: "Accueil"
        LigneBascule {
            premiere: true
            cle: "lanceurGrille"
            titre: "Grille des applications"
            sousTitre: "Sinon, le lanceur s’ouvre sur le champ seul"
        }
        LigneBascule {
            visible: Config.lanceurGrille
            cle: "lanceurDock"
            titre: "Applis du dock en premier"
        }
        LigneBascule {
            visible: Config.lanceurGrille
            cle: "lanceurSouvent"
            titre: "Applis souvent utilisées"
            sousTitre: "Une rangée, sans répéter celles du dock"
        }
        LigneBascule {
            visible: Config.lanceurGrille
            cle: "lanceurCategories"
            titre: "Catégories"
        }
        LigneSegments {
            visible: Config.lanceurGrille
            cle: "lanceurTaille"
            titre: "Taille des icônes"
            choix: [{ id: 40, nom: "Petites" }, { id: 48, nom: "Moyennes" }, { id: 60, nom: "Grandes" }]
        }
    }
    Groupe {
        titre: "Recherche"
        LigneBascule {
            premiere: true
            cle: "chercherFichiers"
            titre: "Chercher aussi dans les fichiers"
            sousTitre: "Dossier personnel, jusqu’à 5 niveaux de dossiers, sans les dossiers cachés"
        }
        Repeater {
            model: Sources.liste
            LigneBascule {
                required property var modelData
                cle: modelData.cle
                titre: modelData.nom
                sousTitre: modelData.description
            }
        }
        LigneListe {
            visible: Config.chercherWeb
            cle: "moteurWeb"
            titre: "Moteur de recherche"
            choix: Sources.web.moteurs
        }
    }
}
