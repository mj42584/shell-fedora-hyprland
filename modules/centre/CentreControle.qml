import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.services
import qs.composants

// Centre de contrôle = réglages rapides de GNOME (panel.js, quickSettings.js, status/system.js).
// Ordre : ligne système, curseurs, grille de boutons.
// Écart voulu avec GNOME : une flèche ouvre une sous-page qui remplace tout le contenu (façon Windows 11),
// avec les fondus de GNOME. Variantes gardées : zoom-fondu (a322309), carte sous la rangée comme GNOME (ac65e01).
// Contenu seul (400 px) : le cadre vient du panneau (barre complète) ou de la pastille.
Item {
    id: root

    property bool actif: false
    property string ecran
    // Pastille à pages : la batterie et Éteindre sont dans son en-tête fixe, la ligne système disparaît
    property bool ligneSysteme: true
    property real margeHaut: Theme.centre.marge
    // La pastille anime déjà sa propre hauteur (ressort) : si celle-ci suivait une hauteur elle-même animée,
    // le ressort repartirait à chaque image et le panneau grandirait très lentement, après le contenu.
    property bool animerHauteur: true
    readonly property string page: actif ? Etat.page : ""
    // Sous-page pleine au rythme de GNOME (20 déc., « solution B ») : la vue affichée s'efface (150 ms),
    // le panneau prend la hauteur de l'autre vue (200 ms), puis celle-ci apparaît en fondu (150 ms). Aucun mouvement.
    // vue = ce qui est affiché ("" = vue principale) ; elle ne suit page qu'une fois l'ancienne vue effacée.
    property string vue: ""
    property string pageGardee: ""
    property real opaciteVue: 1
    onPageChanged: {
        bascule.stop();
        reapparition.stop();
        if (!actif) {
            vue = page;
            opaciteVue = 1;
        } else if (page !== vue) {
            bascule.start();
        } else {
            // Retour avant la fin du fondu sortant : la même vue revient
            reapparition.start();
        }
    }
    NumberAnimation {
        id: reapparition
        target: root
        property: "opaciteVue"
        to: 1
        duration: 150
        easing.type: Easing.OutQuad
    }
    onVueChanged: if (vue !== "") pageGardee = vue
    SequentialAnimation {
        id: bascule
        NumberAnimation {
            target: root
            property: "opaciteVue"
            to: 0
            duration: 150
            easing.type: Easing.OutQuad
        }
        ScriptAction {
            script: root.vue = root.page
        }
        PauseAnimation {
            duration: 200
        }
        NumberAnimation {
            target: root
            property: "opaciteVue"
            to: 1
            duration: 150
            easing.type: Easing.OutQuad
        }
    }
    function ouvrirPage(p) {
        Etat.page = p;
    }
    function lancer(cmd) {
        Etat.fermer();
        Quickshell.execDetached(cmd);
    }

    implicitWidth: Theme.centre.largeur
    // Sous-page : au plus la hauteur de la vue principale, au moins son contenu (pas d'espace vide)
    readonly property real hauteurPrincipale: colonne.implicitHeight + margeHaut + Theme.centre.marge
    implicitHeight: vue !== "" ? Math.min(hauteurPrincipale, sousPage.hauteurContenu) : hauteurPrincipale
    clip: true
    Behavior on implicitHeight {
        enabled: root.animerHauteur
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutQuad
        }
    }

    Column {
        id: colonne
        x: Theme.centre.marge
        y: root.margeHaut
        width: parent.width - 2 * Theme.centre.marge
        spacing: Theme.centre.ecart
        visible: root.vue === ""
        opacity: root.opaciteVue

        // ---- Ligne système ----
        Item {
            visible: root.ligneSysteme
            width: parent.width
            height: Theme.centre.boutonRond

            Bouton {
                id: boutonBatterie
                visible: Energie.presente
                height: parent.height
                leftPadding: 14
                rightPadding: 14
                fond: Theme.bouton
                Accessible.name: "Batterie " + Energie.pourcent + " %, mode d’alimentation"
                onClicked: root.ouvrirPage("energie")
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
                        Etat.captureOuverte = true;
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
                    id: boutonEteindre
                    icone: "eteindre"
                    Accessible.name: "Menu Éteindre"
                    onClicked: root.ouvrirPage("eteindre")
                }
            }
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
                id: boutonSon
                icone: "droite"
                Accessible.name: "Sortie son"
                onClicked: root.ouvrirPage("son")
            }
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
        Grid {
            columns: 2
            spacing: Theme.centre.ecart
            Repeater {
                model: grille.boutons
                BoutonRapide {
                    id: tuile
                    required property var modelData
                    width: (colonne.width - Theme.centre.ecart) / 2
                    icone: modelData.icone
                    titre: modelData.titre
                    sousTitre: modelData.sousTitre ?? ""
                    coche: modelData.coche
                    aMenu: !!modelData.page
                    onClicked: modelData.basculer()
                    onOuvrirMenu: root.ouvrirPage(modelData.id)
                }
            }
        }
    }

    // ---- Sous-page ----
    SousPage {
        id: sousPage
        readonly property var p: sousPages[root.pageGardee] ?? null
        width: parent.width
        height: parent.height
        visible: root.vue !== ""
        opacity: root.opaciteVue
        titre: p?.titre ?? ""
        aInterrupteur: !!p?.basculer
        active: p?.active ?? false
        elements: p?.elements ?? []
        vide: p?.vide ?? ""
        // Lien masqué tant qu'aucune appli n'est réglée dans config.json (commande vide)
        parametres: (p?.commandeParametres?.length ?? 0) > 0 ? p.parametres : ""
        onRetour: root.ouvrirPage("")
        onBasculer: p.basculer()
        onOuvrirParametres: root.lancer(p.commandeParametres)

        readonly property var sousPages: ({
            wifi: {
                titre: "Wi-Fi", active: Reseau.wifiActive, basculer: Reseau.basculerWifi,
                elements: Reseau.wifiActive ? Reseau.reseaux.map(r => ({
                    nom: r.ssid, icone: Reseau.iconeSignal(r.signal), protege: r.securise,
                    coche: r.actif, etat: r.actif ? "Connecté" : "",
                    choisir: () => Reseau.connecter(r.ssid)
                })) : [],
                vide: Reseau.wifiActive ? "Aucun réseau" : "Wi-Fi désactivé",
                parametres: "Paramètres Wi-Fi", commandeParametres: Config.commandeParametresWifi
            },
            bluetooth: {
                titre: "Bluetooth", active: Bt.actif, basculer: Bt.basculer,
                elements: Bt.actif ? Bt.appareils.map(d => ({
                    nom: d.name, icone: (d.icon || "bluetooth-active"),
                    coche: d.connected, etat: d.connected ? "Connecté" : "",
                    choisir: () => Bt.basculerAppareil(d)
                })) : [],
                vide: !Bt.disponible ? "Pas d’adaptateur Bluetooth" : Bt.actif ? "Aucun appareil appairé" : "Bluetooth désactivé",
                parametres: "Paramètres Bluetooth", commandeParametres: Config.commandeParametresBluetooth
            },
            energie: {
                titre: "Mode d’alimentation",
                elements: Energie.profils.map(p => ({
                    nom: p.nom, icone: p.icone, coche: Energie.profil === p.valeur,
                    choisir: () => Energie.choisirProfil(p.valeur)
                })),
                parametres: "Paramètres d’alimentation", commandeParametres: Config.commandeParametresEnergie
            },
            son: {
                titre: "Sortie son",
                elements: Audio.sorties.slice().sort((a, b) => (b === Audio.sortie) - (a === Audio.sortie)).map(n => ({
                    nom: Audio.nomNoeud(n), icone: (n.name ?? "").startsWith("bluez") ? "casque" : "haut-parleurs",
                    coche: n === Audio.sortie, choisir: () => Audio.choisirSortie(n)
                })),
                vide: "Aucune sortie",
                parametres: "Paramètres son", commandeParametres: Config.commandeParametresSon
            },
            antiveille: {
                titre: "Anti-veille", active: AntiVeille.actif, basculer: AntiVeille.basculer,
                elements: AntiVeille.durees.map(d => ({
                    nom: d.nom, icone: "antiveille",
                    coche: AntiVeille.actif && AntiVeille.minutes === d.minutes,
                    choisir: () => AntiVeille.activer(d.minutes)
                }))
            },
            eteindre: {
                titre: "Éteindre",
                elements: [
                    { nom: "Mettre en veille", icone: "veille", choisir: () => root.lancer(["systemctl", "suspend"]) },
                    { nom: "Redémarrer…", icone: "redemarrer", choisir: () => { Etat.fermer(); Etat.extinction = "redemarrer"; } },
                    { nom: "Éteindre…", icone: "eteindre", choisir: () => { Etat.fermer(); Etat.extinction = "eteindre"; } },
                    { nom: "Se déconnecter…", icone: "deconnecter", choisir: () => { Etat.fermer(); Compositeur.quitter(); } }
                ]
            }
        })
    }

    QtObject {
        id: grille
        readonly property var boutons: [
            {
                id: "wifi", icone: Reseau.icone, titre: "Wi-Fi",
                sousTitre: Reseau.connecte?.ssid ?? "",
                coche: Reseau.wifiActive, basculer: Reseau.basculerWifi, page: true
            },
            {
                id: "bluetooth", icone: "bluetooth", titre: "Bluetooth",
                sousTitre: Bt.connecte?.name ?? "",
                coche: Bt.actif, basculer: Bt.basculer, page: true
            },
            {
                id: "energie", icone: Energie.profilActuel.icone, titre: "Énergie",
                sousTitre: Energie.profilActuel.court,
                coche: Energie.profil !== PowerProfile.Balanced, basculer: () => root.ouvrirPage("energie"), page: true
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
                id: "antiveille", icone: "antiveille", titre: "Anti-veille",
                sousTitre: AntiVeille.sousTitre,
                coche: AntiVeille.actif, basculer: AntiVeille.basculer, page: true
            }
        ]
    }
}
