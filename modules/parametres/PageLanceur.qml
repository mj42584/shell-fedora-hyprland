import QtQuick
import qs
import qs.services

// Page « Lanceur »
Page {
    Groupe {
        titre: Langue.tr("Accueil")
        LigneBascule {
            premiere: true
            cle: "lanceurGrille"
            titre: Langue.tr("Grille des applications")
            sousTitre: Langue.tr("Sinon, le lanceur s’ouvre sur le champ seul")
        }
        LigneBascule {
            visible: Config.lanceurGrille
            cle: "lanceurDock"
            titre: Langue.tr("Applis du dock en premier")
        }
        LigneBascule {
            visible: Config.lanceurGrille
            cle: "lanceurSouvent"
            titre: Langue.tr("Applis souvent utilisées")
            sousTitre: Langue.tr("Une rangée, sans répéter celles du dock")
        }
        LigneBascule {
            visible: Config.lanceurGrille
            cle: "lanceurCategories"
            titre: Langue.tr("Catégories")
        }
        LigneSegments {
            visible: Config.lanceurGrille
            cle: "lanceurTaille"
            titre: Langue.tr("Taille des icônes")
            choix: [{ id: 40, nom: Langue.tr("Petites") }, { id: 48, nom: Langue.tr("Moyennes") }, { id: 60, nom: Langue.tr("Grandes") }]
        }
    }
    Groupe {
        titre: Langue.tr("Recherche")
        LigneBascule {
            premiere: true
            cle: "chercherFichiers"
            titre: Langue.tr("Chercher aussi dans les fichiers")
            sousTitre: Langue.tr("Dossier personnel, jusqu’à 5 niveaux de dossiers, sans les dossiers cachés")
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
            titre: Langue.tr("Moteur de recherche")
            choix: Sources.web.moteurs
        }
    }
}
