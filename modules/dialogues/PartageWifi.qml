import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Partager un réseau Wi-Fi enregistré : QR code à scanner et mot de passe (outils/wifi-partage.sh)
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        FondDialogue {
            required property ShellScreen modelData
            screen: modelData
            ouvert: Reseau.partageOuvert
            principal: modelData === Etat.ecranActif
            onAnnuler: Reseau.partageOuvert = false
            // Fondu fini : le mot de passe ne reste pas en mémoire
            onVisibleChanged: if (!visible && !Reseau.partageOuvert) Reseau.oublierPartage()

            Panneau {
                anchors.centerIn: parent
                ouvert: Reseau.partageOuvert

                Column {
                    id: colonne
                    width: 400
                    padding: Theme.espace.xl
                    spacing: Theme.espace.m
                    readonly property real largeur: width - 2 * padding

                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        text: Reseau.partageNom
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: Reseau.partageTexte
                        color: Theme.texteSecondaire
                    }
                    // Fond blanc dans tous les thèmes : sans lui, un téléphone ne lit pas le code
                    Rectangle {
                        visible: Reseau.partageQr !== ""
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 232
                        height: 232
                        radius: Theme.interieur(Theme.arrondi.panneau, Theme.espace.xl)
                        color: "#FFFFFF"
                        Image {
                            anchors.fill: parent
                            source: Reseau.partageQr !== "" ? "data:image/png;base64," + Reseau.partageQr : ""
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            Accessible.role: Accessible.Graphic
                            Accessible.name: Langue.tr("QR code du réseau %1", Reseau.partageNom)
                        }
                    }
                    Texte {
                        width: colonne.largeur
                        visible: Reseau.partageMotDePasse !== ""
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WrapAnywhere
                        text: Reseau.partageMotDePasse
                        textFormat: Text.PlainText
                        font.family: Theme.policeMono
                        font.pixelSize: Theme.taille.libelle
                    }
                    Row {
                        spacing: Theme.espace.m
                        topPadding: Theme.espace.s
                        readonly property bool deux: Reseau.partageMotDePasse !== ""
                        BoutonDialogue {
                            visible: parent.deux
                            width: (colonne.largeur - Theme.espace.m) / 2
                            texte: Reseau.partageCopie ? Langue.tr("Copié") : Langue.tr("Copier")
                            Accessible.name: Langue.tr("Copier le mot de passe")
                            onClicked: Reseau.copierMotDePasse()
                        }
                        BoutonDialogue {
                            width: parent.deux ? (colonne.largeur - Theme.espace.m) / 2 : colonne.largeur
                            texte: Langue.tr("Fermer")
                            principal: true
                            onClicked: Reseau.partageOuvert = false
                        }
                    }
                }
            }
        }
    }
}
