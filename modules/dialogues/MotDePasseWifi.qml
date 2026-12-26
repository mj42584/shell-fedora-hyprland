import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Mot de passe d'un réseau Wi-Fi protégé (comme GNOME), dans le dialogue commun du shell (FondDialogue).
Scope {
    id: root
    readonly property bool ouvert: Reseau.ssidDemande !== ""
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
                        text: "Authentification requise"
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: "Mot de passe ou clé de chiffrement requis pour accéder au réseau sans fil « " + Reseau.ssidDemande + " »."
                        color: Theme.texteSecondaire
                    }
                    ChampMotDePasse {
                        id: champ
                        width: colonne.largeur
                        avecBouton: false
                        occupe: Reseau.connexionEnCours
                        champ.placeholderText: "Mot de passe"
                        onValide: {
                            if (texte !== "" && !occupe)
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
                                champ.texte = "";
                                champ.revele = false;
                                if (root.ouvert)
                                    champ.champ.forceActiveFocus();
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
                            texte: "Annuler"
                            onClicked: Reseau.annulerDemande()
                        }
                        BoutonDialogue {
                            width: (colonne.largeur - Theme.espace.m) / 2
                            texte: Reseau.connexionEnCours ? "Connexion…" : "Se connecter"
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
