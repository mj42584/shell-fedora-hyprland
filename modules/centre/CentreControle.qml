import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.services
import qs.composants

// Centre de contrôle = réglages rapides de GNOME (panel.js, quickSettings.js, status/system.js).
// Ordre : ligne système, curseurs, grille de boutons.
// Une flèche ouvre un sous-menu en carte sous sa rangée, comme GNOME (le zoom-fondu plein panneau : commit a322309).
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
    // Dernière sous-page ouverte : son contenu reste en place pendant qu'elle repart en glissant
    property string pageGardee: ""

    // Sous-menus comme GNOME (quickSettings.js, QuickToggleMenu) : une carte se déplie sous la rangée de l'élément
    // (200 ms, vide), puis son contenu arrive en fondu (200 ms) ; le reste du panneau s'assombrit (-40 %, 400 ms).
    // Fermeture : le contenu s'efface, puis la carte se replie. Une seule carte à la fois, dans la fente de sa rangée.
    property string fente: ""
    readonly property Component composantCarte: carte
    property real deplie: 0
    property real contenu: 0
    property real hauteurContenuCarte: 0
    // shortcut: plafond fixe (≈ 6 lignes), à revoir si une liste doit tenir sans défiler
    readonly property real hauteurCarte: Math.min(320, hauteurContenuCarte)
    readonly property bool carteEnMouvement: ouvertureCarte.running || fermetureCarte.running
    property real attenue: page !== "" ? 1 : 0
    Behavior on attenue {
        NumberAnimation {
            duration: 400
            easing.type: Easing.OutQuad
        }
    }
    readonly property real estompe: 1 - 0.4 * attenue

    function fenteDe(p) {
        if (p === "eteindre")
            return "systeme";
        if (p === "son")
            return "son";
        return "rang" + Math.floor(Math.max(0, grille.boutons.findIndex(b => b.id === p)) / 2);
    }
    onPageChanged: {
        ouvertureCarte.stop();
        fermetureCarte.stop();
        if (!actif) {
            fente = "";
            deplie = 0;
            contenu = 0;
        } else if (page !== "") {
            pageGardee = page;
            const f = fenteDe(page);
            if (fente !== f) {
                fente = f;
                deplie = 0;
            }
            contenu = 0;
            ouvertureCarte.start();
        } else if (fente !== "") {
            fermetureCarte.start();
        }
    }
    SequentialAnimation {
        id: ouvertureCarte
        NumberAnimation {
            target: root
            property: "deplie"
            to: 1
            duration: 200
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "contenu"
            to: 1
            duration: 200
            easing.type: Easing.OutQuad
        }
    }
    SequentialAnimation {
        id: fermetureCarte
        NumberAnimation {
            target: root
            property: "contenu"
            to: 0
            duration: 200
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "deplie"
            to: 0
            duration: 200
            easing.type: Easing.OutQuad
        }
        ScriptAction {
            script: root.fente = ""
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
    // La carte fait partie de la colonne : le panneau grandit avec elle, image par image (pas de Behavior qui la suivrait)
    implicitHeight: colonne.implicitHeight + margeHaut + Theme.centre.marge
    clip: true
    Behavior on implicitHeight {
        enabled: root.animerHauteur && !root.carteEnMouvement
        Anim {}
    }

    Column {
        id: colonne
        x: Theme.centre.marge
        y: root.margeHaut
        width: parent.width - 2 * Theme.centre.marge
        spacing: Theme.centre.ecart

        // ---- Ligne système ----
        Column {
            width: parent.width
            Item {
                visible: root.ligneSysteme
                width: parent.width
                height: Theme.centre.boutonRond
                opacity: root.estompe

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
            Fente {
                cc: root
                nom: "systeme"
            }
        }

        // ---- Curseurs ----
        Column {
            width: parent.width
            Row {
                width: parent.width
                spacing: 6
                opacity: root.estompe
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
            Fente {
                cc: root
                nom: "son"
            }
        }

        // Comme GNOME : le micro n'apparaît que lorsqu'une appli l'utilise
        Row {
            visible: Audio.microUtilise
            width: parent.width
            spacing: 6
            opacity: root.estompe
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
            opacity: root.estompe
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

        // ---- Grille de boutons, 2 colonnes, dans l'ordre de panel.js ; une fente sous chaque rangée ----
        Repeater {
            model: Math.ceil(grille.boutons.length / 2)
            Column {
                id: rang
                required property int index
                width: colonne.width
                Row {
                    spacing: Theme.centre.ecart
                    opacity: root.estompe
                    Repeater {
                        model: grille.boutons.slice(2 * rang.index, 2 * rang.index + 2)
                        BoutonRapide {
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
                Fente {
                    cc: root
                    nom: "rang" + rang.index
                }
            }
        }
    }

    // Fente sous une rangée : la carte y grandit (marge haute comprise), puis son contenu arrive en fondu
    component Fente: Item {
        id: f
        required property string nom
        // Un composant en ligne ne voit pas les id du fichier : le centre de contrôle lui est passé
        required property Item cc
        readonly property bool ici: f.cc.fente === nom
        width: parent ? parent.width : 0
        height: ici ? f.cc.deplie * (Theme.centre.ecart + f.cc.hauteurCarte) : 0
        visible: ici
        Rectangle {
            y: Theme.centre.ecart
            width: parent.width
            height: Math.max(0, parent.height - y)
            radius: Theme.arrondi.bloc
            color: Theme.carte
            clip: true
            Loader {
                id: chargeur
                active: f.ici
                width: parent.width
                height: f.cc.hauteurCarte
                sourceComponent: f.cc.composantCarte
            }
        }
        Binding {
            when: f.ici && chargeur.item
            target: f.cc
            property: "hauteurContenuCarte"
            value: chargeur.item ? chargeur.item.hauteurContenu : 0
        }
    }

    // ---- Contenu de la carte ----
    Component {
        id: carte
        SousPage {
            readonly property var p: sousPages[root.pageGardee] ?? null
            marge: Theme.espace.m
            opacity: root.contenu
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
