import QtQuick
import Quickshell
import qs
import qs.services
import qs.composants

// Page « Réseau » : ce qui sert rarement, pour garder courte la liste du panneau (réseaux enregistrés, réseau masqué, réglages avancés)
Page {
    Groupe {
        LigneBloc {
            premiere: true
            titre: "Wi-Fi"
            sousTitre: !Reseau.carteWifi ? "Pas de carte Wi-Fi" : !Reseau.wifiActive ? "Désactivé" : Reseau.enCours || Reseau.connexionEnCours ? "Connexion…"
                : Reseau.connecte ? Reseau.connecte.name + " · " + Reseau.etatWifi(Reseau.connecte) : "Non connecté"
            Interrupteur {
                visible: Reseau.carteWifi !== null
                checked: Reseau.wifiActive
                Accessible.name: "Wi-Fi"
                onToggled: {
                    Reseau.basculerWifi();
                    checked = Qt.binding(() => Reseau.wifiActive);
                }
            }
        }
        Repeater {
            model: Reseau.filaires
            LigneBloc {
                required property var modelData
                titre: Reseau.nomFilaire(modelData)
                sousTitre: Reseau.etatFilaire(modelData)
                BoutonPilule {
                    texte: modelData.connected ? "Se déconnecter" : "Se connecter"
                    enabled: !(modelData.network?.stateChanging ?? true)
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.network.connect()
                }
            }
        }
        LigneBloc {
            visible: Reseau.portail
            titre: "Connexion à terminer"
            sousTitre: "Ce réseau demande de passer par sa page avant de donner accès à Internet"
            BoutonPilule {
                texte: "Ouvrir la page"
                principal: true
                onClicked: Reseau.ouvrirPortail()
            }
        }
    }
    Groupe {
        titre: "Réseaux enregistrés"
        LigneBloc {
            visible: Reseau.enregistres.length === 0
            premiere: true
            titre: "Aucun réseau"
        }
        Repeater {
            model: Reseau.enregistres
            LigneBloc {
                id: ligne
                required property var modelData
                required property int index
                premiere: index === 0
                titre: modelData.name
                sousTitre: Reseau.etatWifi(modelData) || (Reseau.wifiActive && modelData.signalStrength <= 0 ? "Hors de portée" : "")
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Connexion auto"
                    font.pixelSize: Theme.taille.secondaire
                    color: Theme.texteSecondaire
                }
                Interrupteur {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Reseau.auto(ligne.modelData)
                    Accessible.name: "Connexion automatique à " + ligne.titre
                    onToggled: {
                        Reseau.basculerAuto(ligne.modelData);
                        checked = Qt.binding(() => Reseau.auto(ligne.modelData));
                    }
                }
                BoutonPilule {
                    texte: "Oublier"
                    Accessible.name: "Oublier " + ligne.titre
                    onClicked: ligne.modelData.forget()
                }
            }
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: "Réseau masqué"
            sousTitre: "Un réseau qui n’apparaît pas dans la liste, à rejoindre par son nom"
            BoutonPilule {
                texte: "Rejoindre…"
                enabled: Reseau.carteWifi !== null && Reseau.wifiActive
                onClicked: Reseau.demanderMasque()
            }
        }
        LigneBloc {
            visible: Config.commandeParametresWifi.length > 0
            titre: "Réglages avancés"
            sousTitre: "Adresse IP fixe, DNS, VPN, Wi-Fi d’entreprise"
            BoutonPilule {
                texte: "Ouvrir…"
                onClicked: Quickshell.execDetached(Config.commandeParametresWifi)
            }
        }
    }
}
