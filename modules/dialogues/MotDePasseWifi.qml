import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Mot de passe d'un réseau Wi-Fi protégé, ou nom et mot de passe d'un réseau masqué (comme GNOME), dans le dialogue commun du shell (FondDialogue).
Scope {
    id: root
    readonly property bool masque: Reseau.demandeMasque
    readonly property bool ouvert: Reseau.ssidDemande !== "" || masque
    // La pastille se referme : le dialogue prend le clavier
    onOuvertChanged: if (ouvert) Etat.fermer()

    Variants {
        model: Quickshell.screens

        FondDialogue {
            required property ShellScreen modelData
            screen: modelData
            ouvert: root.ouvert
            principal: modelData === Etat.ecranActif
            onAnnuler: Reseau.annulerDemande()

            Panneau {
                anchors.centerIn: parent
                ouvert: root.ouvert

                Column {
                    id: colonne
                    width: 400
                    padding: Theme.espace.xl
                    spacing: Theme.espace.m
                    readonly property real largeur: width - 2 * padding

                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        text: root.masque ? Langue.tr("Réseau masqué") : Langue.tr("Authentification requise")
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.masque ? Langue.tr("Tapez le nom exact du réseau. Laissez le mot de passe vide s’il n’en a pas.")
                            : Langue.tr("Mot de passe ou clé de chiffrement requis pour accéder au réseau sans fil « %1 ».", Reseau.ssidDemande)
                        color: Theme.texteSecondaire
                    }
                    ChampMotDePasse {
                        id: nom
                        visible: root.masque
                        width: colonne.largeur
                        avecBouton: false
                        secret: false
                        occupe: Reseau.connexionEnCours
                        champ.placeholderText: Langue.tr("Nom du réseau")
                        onValide: champ.champ.forceActiveFocus()
                    }
                    ChampMotDePasse {
                        id: champ
                        width: colonne.largeur
                        avecBouton: false
                        occupe: Reseau.connexionEnCours
                        champ.placeholderText: Langue.tr("Mot de passe")
                        onValide: {
                            if (occupe)
                                return;
                            if (root.masque && nom.texte !== "")
                                Reseau.connecterMasque(nom.texte, texte);
                            else if (!root.masque && texte !== "")
                                Reseau.connecterAvecMotDePasse(texte);
                        }
                        // Refusé : le texte reste, sélectionné, à corriger ou à remplacer
                        onOccupeChanged: if (!occupe && root.ouvert) {
                            champ.champ.forceActiveFocus();
                            champ.champ.selectAll();
                        }
                        Connections {
                            target: root
                            function onOuvertChanged() {
                                // Ni le texte ni l'œil ouvert ne passent au réseau suivant
                                nom.texte = "";
                                champ.texte = "";
                                champ.revele = false;
                                if (root.ouvert)
                                    (root.masque ? nom : champ).champ.forceActiveFocus();
                            }
                        }
                    }
                    Texte {
                        width: colonne.largeur
                        visible: text !== ""
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: Reseau.erreurWifi
                        font.pixelSize: Theme.taille.secondaire
                        font.weight: Theme.poidsFort
                        color: Theme.erreur
                    }
                    Row {
                        spacing: Theme.espace.m
                        topPadding: Theme.espace.s
                        BoutonDialogue {
                            width: (colonne.largeur - Theme.espace.m) / 2
                            texte: Langue.tr("Annuler")
                            onClicked: Reseau.annulerDemande()
                        }
                        BoutonDialogue {
                            width: (colonne.largeur - Theme.espace.m) / 2
                            texte: Reseau.connexionEnCours ? Langue.tr("Connexion…") : Langue.tr("Se connecter")
                            principal: true
                            enabled: !Reseau.connexionEnCours
                            onClicked: champ.valide()
                        }
                    }
                }
            }
        }
    }
}
