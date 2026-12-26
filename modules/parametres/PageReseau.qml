import QtQuick
import Quickshell
import Quickshell.Networking
import qs
import qs.services
import qs.composants

// Page « Réseau » : tout ce que fait la liste du panneau, et ce qui sert rarement (réseaux enregistrés, réseau masqué, réglages avancés)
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
                    readonly property bool enCours: modelData.state === ConnectionState.Connecting
                    texte: enCours ? "Annuler" : modelData.connected ? "Se déconnecter" : "Se connecter"
                    enabled: modelData.network !== null && modelData.state !== ConnectionState.Disconnecting
                    onClicked: enCours || modelData.connected ? modelData.disconnect() : modelData.network.connect()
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
        visible: Reseau.carteWifi !== null && Reseau.wifiActive
        titre: "Réseaux à portée"
        LigneBloc {
            visible: Reseau.reseaux.length === 0
            premiere: true
            titre: "Recherche des réseaux…"
        }
        Repeater {
            // ScriptModel garde les lignes : la liste est refaite à chaque changement de signal
            model: ScriptModel {
                values: Reseau.reseaux
            }
            LigneBloc {
                id: portee
                required property var modelData
                required property int index
                readonly property bool enCours: Reseau.essai === modelData.name || modelData.state === ConnectionState.Connecting
                premiere: index === 0
                titre: modelData.name
                gras: modelData.connected
                sousTitre: Reseau.etatWifi(modelData)
                gauche: Icone {
                    nom: Reseau.iconeSignal(portee.modelData)
                }
                Icone {
                    visible: Reseau.protege(portee.modelData)
                    anchors.verticalCenter: parent.verticalCenter
                    nom: "protege"
                    couleur: Theme.texteSecondaire
                }
                BoutonPilule {
                    texte: portee.enCours ? "Annuler" : portee.modelData.connected ? "Se déconnecter" : "Se connecter"
                    Accessible.name: texte + " : " + portee.titre
                    enabled: portee.enCours || !portee.modelData.stateChanging && Reseau.essai === ""
                    onClicked: portee.enCours ? Reseau.annuler(portee.modelData) : portee.modelData.connected ? portee.modelData.disconnect() : Reseau.connecter(portee.modelData)
                }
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
