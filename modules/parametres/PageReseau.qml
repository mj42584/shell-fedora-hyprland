import QtQuick
import Quickshell
import Quickshell.Networking
import qs
import qs.services
import qs.composants

// Page « Réseau » : tout ce que fait la liste du panneau, et ce qui sert rarement (réseaux enregistrés, réseau masqué, réglages avancés)
Page {
    id: root
    // Carte dont les adresses sont affichées, par son nom
    property string details: ""
    Groupe {
        LigneBloc {
            premiere: true
            titre: "Wi-Fi"
            sousTitre: !Reseau.carteWifi ? Langue.tr("Pas de carte Wi-Fi") : !Reseau.wifiActive ? Langue.tr("Désactivé") : Reseau.enCours || Reseau.connexionEnCours ? Langue.tr("Connexion…")
                : Reseau.connecte ? Reseau.connecte.name + " · " + Reseau.etatWifi(Reseau.connecte) : Langue.tr("Non connecté")
            BoutonPilule {
                visible: Reseau.connecte !== null
                texte: adresses.visible ? Langue.tr("Masquer") : Langue.tr("Détails")
                Accessible.name: texte + " : Wi-Fi"
                onClicked: root.details = adresses.visible ? "" : adresses.carte
            }
            Interrupteur {
                anchors.verticalCenter: parent.verticalCenter
                visible: Reseau.carteWifi !== null
                checked: Reseau.wifiActive
                Accessible.name: "Wi-Fi"
                onToggled: {
                    Reseau.basculerWifi();
                    checked = Qt.binding(() => Reseau.wifiActive);
                }
            }
        }
        DetailsReseau {
            id: adresses
            visible: Reseau.connecte !== null && root.details === carte
            carte: Reseau.carteWifi?.name ?? ""
        }
        Repeater {
            model: Reseau.filaires
            Column {
                id: filaire
                required property var modelData
                width: parent.width
                LigneBloc {
                    titre: Reseau.nomFilaire(modelData)
                    sousTitre: Reseau.etatFilaire(modelData)
                    BoutonPilule {
                        visible: modelData.connected
                        texte: adressesFilaire.visible ? Langue.tr("Masquer") : Langue.tr("Détails")
                        Accessible.name: texte + " : " + Reseau.nomFilaire(modelData)
                        onClicked: root.details = adressesFilaire.visible ? "" : modelData.name
                    }
                    BoutonPilule {
                        readonly property bool enCours: modelData.state === ConnectionState.Connecting
                        texte: enCours ? Langue.tr("Annuler") : modelData.connected ? Langue.tr("Se déconnecter") : Langue.tr("Se connecter")
                        enabled: modelData.network !== null && modelData.state !== ConnectionState.Disconnecting
                        onClicked: enCours || modelData.connected ? modelData.disconnect() : modelData.network.connect()
                    }
                }
                DetailsReseau {
                    id: adressesFilaire
                    visible: filaire.modelData.connected && root.details === carte
                    carte: filaire.modelData.name
                }
            }
        }
        LigneBloc {
            visible: Reseau.portail
            titre: Langue.tr("Connexion à terminer")
            sousTitre: Langue.tr("Ce réseau demande de passer par sa page avant de donner accès à Internet")
            BoutonPilule {
                texte: Langue.tr("Ouvrir la page")
                principal: true
                onClicked: Reseau.ouvrirPortail()
            }
        }
    }
    Groupe {
        visible: Reseau.carteWifi !== null && Reseau.wifiActive
        titre: Langue.tr("Réseaux à portée")
        LigneBloc {
            visible: Reseau.reseaux.length === 0
            premiere: true
            titre: Langue.tr("Recherche des réseaux…")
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
                    texte: portee.enCours ? Langue.tr("Annuler") : portee.modelData.connected ? Langue.tr("Se déconnecter") : Langue.tr("Se connecter")
                    Accessible.name: texte + " : " + portee.titre
                    enabled: portee.enCours || !portee.modelData.stateChanging && Reseau.essai === ""
                    onClicked: portee.enCours ? Reseau.annuler(portee.modelData) : portee.modelData.connected ? portee.modelData.disconnect() : Reseau.connecter(portee.modelData)
                }
            }
        }
    }
    Groupe {
        titre: Langue.tr("Réseaux enregistrés")
        LigneBloc {
            visible: Reseau.enregistres.length === 0
            premiere: true
            titre: Langue.tr("Aucun réseau")
        }
        Repeater {
            model: Reseau.enregistres
            LigneBloc {
                id: ligne
                required property var modelData
                required property int index
                premiere: index === 0
                titre: modelData.name
                sousTitre: Reseau.etatWifi(modelData) || (Reseau.wifiActive && modelData.signalStrength <= 0 ? Langue.tr("Hors de portée") : "")
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Langue.tr("Connexion auto")
                    font.pixelSize: Theme.taille.secondaire
                    color: Theme.texteSecondaire
                }
                Interrupteur {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Reseau.auto(ligne.modelData)
                    Accessible.name: Langue.tr("Connexion automatique à %1", ligne.titre)
                    onToggled: {
                        Reseau.basculerAuto(ligne.modelData);
                        checked = Qt.binding(() => Reseau.auto(ligne.modelData));
                    }
                }
                BoutonPilule {
                    visible: Reseau.partageable(ligne.modelData)
                    texte: Langue.tr("Partager")
                    Accessible.name: Langue.tr("Partager %1", ligne.titre)
                    onClicked: Reseau.partager(ligne.modelData)
                }
                BoutonPilule {
                    texte: Langue.tr("Oublier")
                    Accessible.name: Langue.tr("Oublier %1", ligne.titre)
                    onClicked: ligne.modelData.forget()
                }
            }
        }
    }
    Groupe {
        LigneBloc {
            premiere: true
            titre: Langue.tr("Réseau masqué")
            sousTitre: Langue.tr("Un réseau qui n’apparaît pas dans la liste, à rejoindre par son nom")
            BoutonPilule {
                texte: Langue.tr("Rejoindre…")
                enabled: Reseau.carteWifi !== null && Reseau.wifiActive
                onClicked: Reseau.demanderMasque()
            }
        }
        LigneBloc {
            visible: Config.commandeParametresWifi.length > 0
            titre: Langue.tr("Réglages avancés")
            sousTitre: Langue.tr("Adresse IP fixe, DNS, VPN, Wi-Fi d’entreprise")
            BoutonPilule {
                texte: Langue.tr("Ouvrir…")
                onClicked: Quickshell.execDetached(Config.commandeParametresWifi)
            }
        }
        LigneBloc {
            titre: "nmtui"
            sousTitre: Langue.tr("Les mêmes réglages, dans un terminal")
            BoutonPilule {
                texte: Langue.tr("Ouvrir…")
                Accessible.name: Langue.tr("Ouvrir nmtui")
                onClicked: Quickshell.execDetached(Config.terminal.concat(["nmtui"]))
            }
        }
    }
}
