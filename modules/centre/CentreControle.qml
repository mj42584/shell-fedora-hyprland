import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.services
import qs.composants

// Centre de contrôle = réglages rapides de GNOME (panel.js, quickSettings.js, status/system.js).
// Ordre : ligne système, curseurs, grille de boutons. Un menu se déplie sous la ligne de son bouton.
// Contenu seul (400 px) : le cadre vient du panneau (barre complète) ou de la pastille.
Item {
    id: root

    property bool actif: false
    property string ecran
    // "" | "eteindre" | "son" | "wifi" | "bluetooth" | "energie"
    property string menu: ""

    onActifChanged: if (!actif) menu = ""

    function basculerMenu(m) {
        menu = menu === m ? "" : m;
    }
    function lancer(cmd) {
        Etat.fermer();
        Quickshell.execDetached(cmd);
    }

    implicitWidth: Theme.centre.largeur
    implicitHeight: colonne.implicitHeight + 2 * Theme.centre.marge

    Column {
        id: colonne
        x: Theme.centre.marge
        y: Theme.centre.marge
        width: parent.width - 2 * Theme.centre.marge
        spacing: Theme.centre.ecart

        // ---- Ligne système ----
        Item {
            width: parent.width
            height: Theme.centre.boutonRond

            Bouton {
                visible: Energie.presente
                height: parent.height
                leftPadding: 14
                rightPadding: 14
                fond: Theme.bouton
                Accessible.name: "Batterie " + Energie.pourcent + " %, paramètres d’alimentation"
                onClicked: root.lancer(Config.commandeParametresEnergie)
                contentItem: Row {
                    spacing: 6
                    IconeBatterie {
                        anchors.verticalCenter: parent.verticalCenter
                        niveau: Energie.niveau
                        enCharge: Energie.enCharge
                    }
                    Texte {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Energie.pourcent + " %"
                        font.weight: Theme.poidsFort
                    }
                }
            }

            Row {
                anchors.right: parent.right
                spacing: Theme.espace.m
                BoutonRond {
                    icone: "capture"
                    Accessible.name: "Capture d’écran"
                    onClicked: {
                        Etat.fermer();
                        capture.start();
                    }
                }
                BoutonRond {
                    icone: "parametres"
                    Accessible.name: "Paramètres"
                    onClicked: root.lancer(Config.commandeParametres)
                }
                BoutonRond {
                    icone: "verrou"
                    Accessible.name: "Verrouiller l’écran"
                    onClicked: {
                        Etat.fermer();
                        Etat.verrouille = true;
                    }
                }
                BoutonRond {
                    icone: "eteindre"
                    Accessible.name: "Menu Éteindre"
                    fond: root.menu === "eteindre" ? Theme.boutonSurvol : Theme.bouton
                    onClicked: root.basculerMenu("eteindre")
                }
            }
        }

        MenuRapide {
            visible: root.menu === "eteindre"
            width: parent.width
            icone: "eteindre"
            titre: "Éteindre"
            elements: [
                { nom: "Mettre en veille", choisir: () => root.lancer(["systemctl", "suspend"]) },
                { nom: "Redémarrer…", choisir: () => { Etat.fermer(); Etat.extinction = "redemarrer"; } },
                { nom: "Éteindre…", choisir: () => { Etat.fermer(); Etat.extinction = "eteindre"; } },
                { nom: "Se déconnecter…", choisir: () => { Etat.fermer(); Niri.action("Quit", { skip_confirmation: false }); } }
            ]
        }

        // ---- Curseurs ----
        Row {
            width: parent.width
            spacing: 6
            BoutonRond {
                icone: Audio.icone
                fond: "transparent"
                Accessible.name: Audio.muet ? "Rétablir le son" : "Couper le son"
                onClicked: Audio.basculerMuet()
            }
            Curseur {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 2 * 36 - 2 * 6
                value: Audio.muet ? 0 : Audio.volume
                onMoved: Audio.regler(value)
                Accessible.name: "Volume"
            }
            BoutonRond {
                icone: root.menu === "son" ? "bas" : "droite"
                tailleIcone: 14
                Accessible.name: "Sortie son"
                onClicked: root.basculerMenu("son")
            }
        }

        MenuRapide {
            visible: root.menu === "son"
            width: parent.width
            icone: "casque"
            titre: "Sortie son"
            elements: Audio.sorties.map(n => ({
                nom: Audio.nomNoeud(n),
                coche: n === Audio.sortie,
                choisir: () => Audio.choisirSortie(n)
            }))
            parametres: "Paramètres son"
            onOuvrirParametres: root.lancer(Config.commandeParametresSon)
        }

        // Comme GNOME : le micro n'apparaît que lorsqu'une appli l'utilise
        Row {
            visible: Audio.microUtilise
            width: parent.width
            spacing: 6
            BoutonRond {
                icone: "micro"
                fond: "transparent"
                Accessible.name: Audio.microMuet ? "Réactiver le micro" : "Couper le micro"
                onClicked: Audio.basculerMicroMuet()
            }
            Curseur {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 36 - 6
                value: Audio.microMuet ? 0 : Audio.volumeMicro
                onMoved: Audio.reglerMicro(value)
                Accessible.name: "Micro"
            }
        }

        Row {
            visible: Luminosite.disponible
            width: parent.width
            spacing: 6
            Item {
                width: 36
                height: 36
                Icone {
                    anchors.centerIn: parent
                    nom: "soleil"
                }
            }
            Curseur {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 36 - 6
                value: Luminosite.niveau
                onMoved: Luminosite.regler(value)
                Accessible.name: "Luminosité"
            }
        }

        // ---- Grille de boutons, 2 colonnes, dans l'ordre de panel.js ----
        Repeater {
            model: [[0, 1], [2, 3], [4, 5], [6, 7]]

            Column {
                id: rangee
                required property var modelData
                readonly property var boutons: modelData.map(i => grille.boutons[i])
                readonly property var menuIci: boutons.find(b => b.id === root.menu && b.menu) ?? null
                width: colonne.width
                spacing: Theme.centre.ecart

                Row {
                    spacing: Theme.centre.ecart
                    Repeater {
                        model: rangee.boutons
                        BoutonRapide {
                            required property var modelData
                            width: (colonne.width - Theme.centre.ecart) / 2
                            icone: modelData.icone
                            titre: modelData.titre
                            sousTitre: modelData.sousTitre ?? ""
                            coche: modelData.coche
                            aMenu: !!modelData.menu
                            menuOuvert: root.menu === modelData.id
                            onClicked: modelData.basculer()
                            onOuvrirMenu: root.basculerMenu(modelData.id)
                        }
                    }
                }

                MenuRapide {
                    visible: rangee.menuIci !== null
                    width: colonne.width
                    icone: rangee.menuIci?.icone ?? ""
                    titre: rangee.menuIci?.titre ?? ""
                    sousTitre: rangee.menuIci?.sousTitre ?? ""
                    actif: rangee.menuIci?.coche ?? false
                    elements: rangee.menuIci?.menu ?? []
                    vide: rangee.menuIci?.vide ?? ""
                    parametres: rangee.menuIci?.parametres ?? ""
                    onOuvrirParametres: root.lancer(rangee.menuIci.commandeParametres)
                }
            }
        }
    }

    QtObject {
        id: grille
        readonly property var boutons: [
            {
                id: "wifi", icone: Reseau.icone, titre: "Wi-Fi",
                sousTitre: Reseau.connecte?.ssid ?? "",
                coche: Reseau.wifiActive, basculer: Reseau.basculerWifi,
                menu: Reseau.reseaux.slice(0, 8).map(r => ({
                    nom: r.ssid, indice: r.securise && !r.actif ? "protégé" : "", coche: r.actif,
                    choisir: () => Reseau.connecter(r.ssid)
                })),
                vide: Reseau.wifiActive ? "Aucun réseau" : "Wi-Fi désactivé",
                parametres: "Paramètres Wi-Fi", commandeParametres: Config.commandeParametresWifi
            },
            {
                id: "bluetooth", icone: "bluetooth", titre: "Bluetooth",
                sousTitre: Bt.connecte?.name ?? "",
                coche: Bt.actif, basculer: Bt.basculer,
                menu: Bt.appareils.map(d => ({
                    nom: d.name, indice: d.connected ? "connecté" : "", coche: d.connected,
                    choisir: () => Bt.basculerAppareil(d)
                })),
                vide: Bt.disponible ? "Aucun appareil appairé" : "Pas d’adaptateur Bluetooth",
                parametres: "Paramètres Bluetooth", commandeParametres: Config.commandeParametresBluetooth
            },
            {
                id: "energie", icone: "energie", titre: "Mode d’alimentation",
                sousTitre: Energie.nomProfil,
                coche: Energie.profil !== PowerProfile.Balanced, basculer: () => root.basculerMenu("energie"),
                menu: Energie.profils.map(p => ({
                    nom: p.nom, coche: Energie.profil === p.valeur, choisir: () => Energie.choisirProfil(p.valeur)
                })),
                parametres: "Paramètres d’alimentation", commandeParametres: Config.commandeParametresEnergie
            },
            {
                id: "nuit", icone: "nuit", titre: "Éclairage nocturne",
                coche: Nuit.actif, basculer: Nuit.basculer
            },
            {
                id: "sombre", icone: "sombre", titre: "Style sombre",
                coche: Theme.styleSombre, basculer: Theme.basculerStyleSombre
            },
            {
                id: "deranger", icone: "deranger", titre: "Ne pas déranger",
                coche: Notifs.nePasDeranger, basculer: Notifs.basculerNePasDeranger
            },
            {
                id: "avion", icone: "avion", titre: "Mode avion",
                coche: Reseau.avion, basculer: Reseau.basculerAvion
            },
            {
                id: "barre", icone: "barre", titre: "Barre",
                sousTitre: Etat.pastille ? "Pastille" : "Complète",
                coche: Etat.pastille, basculer: Etat.basculerBarre
            }
        ]
    }

    // Laisser le panneau se fermer avant la capture
    Timer {
        id: capture
        interval: Theme.dureeFermer + 50
        onTriggered: Niri.action("Screenshot", { show_pointer: false })
    }
}
