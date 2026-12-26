import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.UPower
import qs
import qs.services
import qs.composants

// Page Réglages de la pastille = réglages rapides de GNOME (panel.js, quickSettings.js) : curseurs, grille de boutons.
// La batterie, les paramètres et Éteindre sont dans l'en-tête fixe de la pastille.
// Écart voulu avec GNOME : une flèche ouvre une sous-page qui remplace tout le contenu (façon Windows 11),
// avec les fondus de GNOME. Variantes gardées : zoom-fondu (a322309), carte sous la rangée comme GNOME (ac65e01).
// Contenu seul (400 px) : le cadre vient de la pastille, qui anime aussi la hauteur (ressort).
Item {
    id: root

    property bool actif: false
    property string ecran
    readonly property string page: actif ? Etat.page : ""
    // Sous-page pleine au rythme de GNOME (20 déc., « solution B ») : la vue affichée s'efface (150 ms),
    // la pastille prend la hauteur de l'autre vue (200 ms), puis celle-ci apparaît en fondu (150 ms). Aucun mouvement.
    // vue = ce qui est affiché ("" = vue principale) ; elle ne suit page qu'une fois l'ancienne vue effacée.
    property string vue: ""
    property string pageGardee: ""
    property real opaciteVue: 1
    onPageChanged: {
        bascule.stop();
        reapparition.stop();
        // Fermeture : la sous-page part avec la pastille, sans repasser par la vue principale
        if (!actif)
            return;
        if (page !== vue) {
            bascule.start();
        } else {
            // Retour avant la fin du fondu sortant : la même vue revient
            reapparition.start();
        }
    }
    // Rouverte : la vue demandée d'emblée
    onActifChanged: if (actif) {
        bascule.stop();
        reapparition.stop();
        vue = page;
        opaciteVue = 1;
    }
    NumberAnimation {
        id: reapparition
        target: root
        property: "opaciteVue"
        to: 1
        duration: Theme.dureeFermer
        easing.type: Easing.OutQuad
    }
    onVueChanged: if (vue !== "") pageGardee = vue
    SequentialAnimation {
        id: bascule
        NumberAnimation {
            target: root
            property: "opaciteVue"
            to: 0
            duration: Theme.dureeFermer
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
            duration: Theme.dureeFermer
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
    readonly property real hauteurPrincipale: colonne.implicitHeight + Theme.espace.s + Theme.centre.marge
    implicitHeight: vue !== "" ? Math.min(hauteurPrincipale, sousPage.hauteurContenu) : hauteurPrincipale
    clip: true
    Column {
        id: colonne
        x: Theme.centre.marge
        y: Theme.espace.s
        width: parent.width - 2 * Theme.centre.marge
        spacing: Theme.centre.ecart
        visible: root.vue === ""
        opacity: root.opaciteVue

        // ---- Curseurs ----
        Row {
            width: parent.width
            spacing: 6
            BoutonRond {
                icone: Audio.icone
                fond: "transparent"
                Accessible.name: Audio.muet ? Langue.tr("Rétablir le son") : Langue.tr("Couper le son")
                onClicked: Audio.basculerMuet()
            }
            Curseur {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 2 * 36 - 2 * 6
                value: Audio.muet ? 0 : Audio.volume
                onMoved: Audio.regler(value)
                Accessible.name: Langue.tr("Volume")
            }
            BoutonRond {
                id: boutonSon
                icone: "droite"
                Accessible.name: Langue.tr("Sortie son")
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
                Accessible.name: Audio.microMuet ? Langue.tr("Réactiver le micro") : Langue.tr("Couper le micro")
                onClicked: Audio.basculerMicroMuet()
            }
            Curseur {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 36 - 6
                value: Audio.microMuet ? 0 : Audio.volumeMicro
                onMoved: Audio.reglerMicro(value)
                Accessible.name: Langue.tr("Micro")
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
                Accessible.name: Langue.tr("Luminosité")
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
        parametres: p?.pageParametres || (p?.commandeParametres?.length ?? 0) > 0 ? p.parametres : ""
        onRetour: root.ouvrirPage("")
        onBasculer: p.basculer()
        onOuvrirParametres: p.pageParametres ? Etat.ouvrirParametres(p.pageParametres) : root.lancer(p.commandeParametres)

        // Page de connexion d'un hôtel, sur la connexion qui sert (l'Ethernet passe avant le Wi-Fi)
        function page(c) {
            return Reseau.portail && c.connected && (!Reseau.filaire || c === Reseau.filaire) ? [{ nom: Langue.tr("Ouvrir la page"), faire: Reseau.ouvrirPortail }] : [];
        }
        readonly property var sousPages: ({
            wifi: {
                titre: "Wi-Fi", active: Reseau.wifiActive, basculer: Reseau.basculerWifi,
                elements: Reseau.filaires.map(d => ({
                    nom: Reseau.nomFilaire(d), icone: "filaire",
                    coche: d.connected, etat: Reseau.etatFilaire(d),
                    choisir: d.connected || d.state === ConnectionState.Connecting ? null : () => d.network?.connect(),
                    deplie: d.connected && Reseau.portail,
                    actions: d.connected ? page(d).concat([{ nom: Langue.tr("Se déconnecter"), faire: () => d.disconnect() }])
                        : d.state === ConnectionState.Connecting ? [{ nom: Langue.tr("Annuler"), faire: () => d.disconnect() }] : []
                })).concat(Reseau.reseaux.map(r => {
                    const enCours = Reseau.essai === r.name || r.state === ConnectionState.Connecting;
                    return {
                        nom: r.name, icone: Reseau.iconeSignal(r), protege: Reseau.protege(r),
                        coche: r.connected, etat: Reseau.etatWifi(r), deplie: enCours || page(r).length > 0,
                        choisir: r.connected || enCours ? null : () => Reseau.connecter(r),
                        actions: enCours ? [{ nom: Langue.tr("Annuler"), faire: () => Reseau.annuler(r) }]
                            : page(r).concat(r.connected ? [{ nom: Langue.tr("Se déconnecter"), faire: () => r.disconnect() }] : [])
                    };
                })),
                vide: !Reseau.carteWifi ? Langue.tr("Pas de carte Wi-Fi") : Reseau.wifiActive ? Langue.tr("Recherche des réseaux…") : Langue.tr("Wi-Fi désactivé"),
                parametres: Langue.tr("Paramètres réseau"), pageParametres: "reseau"
            },
            bluetooth: {
                titre: "Bluetooth", active: Bt.actif, basculer: Bt.basculer,
                elements: Bt.actif ? Bt.appareils.map(d => ({
                    nom: d.name, icone: (d.icon || "bluetooth-active"),
                    coche: d.connected, etat: d.connected ? Langue.tr("Connecté") : "",
                    choisir: () => Bt.basculerAppareil(d)
                })) : [],
                vide: !Bt.disponible ? Langue.tr("Pas d’adaptateur Bluetooth") : Bt.actif ? Langue.tr("Aucun appareil appairé") : Langue.tr("Bluetooth désactivé"),
                parametres: Langue.tr("Paramètres Bluetooth"), commandeParametres: Config.commandeParametresBluetooth
            },
            energie: {
                titre: Langue.tr("Mode d’alimentation"),
                elements: Energie.profils.map(p => ({
                    nom: p.nom, icone: p.icone, coche: Energie.profil === p.valeur,
                    choisir: () => Energie.choisirProfil(p.valeur)
                })),
                parametres: Langue.tr("Paramètres d’alimentation"), commandeParametres: Config.commandeParametresEnergie
            },
            son: {
                titre: Langue.tr("Sortie son"),
                elements: Audio.sorties.slice().sort((a, b) => (b === Audio.sortie) - (a === Audio.sortie)).map(n => ({
                    nom: Audio.nomNoeud(n), icone: (n.name ?? "").startsWith("bluez") ? "casque" : "haut-parleurs",
                    coche: n === Audio.sortie, choisir: () => Audio.choisirSortie(n)
                })),
                vide: Langue.tr("Aucune sortie"),
                parametres: Langue.tr("Paramètres son"), commandeParametres: Config.commandeParametresSon
            },
            antiveille: {
                titre: Langue.tr("Anti-veille"), active: AntiVeille.actif, basculer: AntiVeille.basculer,
                elements: AntiVeille.durees.map(d => ({
                    nom: d.nom, icone: "antiveille",
                    coche: AntiVeille.actif && AntiVeille.minutes === d.minutes,
                    choisir: () => AntiVeille.activer(d.minutes)
                }))
            }
        })
    }

    QtObject {
        id: grille
        readonly property string manque: Reseau.manque.charAt(0).toUpperCase() + Reseau.manque.slice(1)
        readonly property var boutons: [
            // Câble utilisé : la tuile montre l'Ethernet, et son clic ouvre la liste au lieu de couper le Wi-Fi
            Reseau.filaire ? {
                id: "wifi", icone: Reseau.icone, titre: "Ethernet",
                sousTitre: Reseau.filaire.connected ? (manque || Langue.tr("Connecté")) : Reseau.etatFilaire(Reseau.filaire),
                coche: Reseau.filaire.connected, basculer: () => root.ouvrirPage("wifi"), page: true
            } : {
                id: "wifi", icone: Reseau.icone, titre: "Wi-Fi",
                sousTitre: Reseau.enCours || Reseau.connexionEnCours ? Langue.tr("Connexion…") : Reseau.connecte ? (manque || Reseau.connecte.name) : "",
                coche: Reseau.wifiActive, basculer: Reseau.basculerWifi, page: true
            },
            {
                id: "bluetooth", icone: "bluetooth", titre: "Bluetooth",
                sousTitre: Bt.connecte?.name ?? "",
                coche: Bt.actif, basculer: Bt.basculer, page: true
            },
            {
                id: "energie", icone: Energie.profilActuel.icone, titre: Langue.tr("Énergie"),
                sousTitre: Energie.profilActuel.court,
                coche: Energie.profil !== PowerProfile.Balanced, basculer: () => root.ouvrirPage("energie"), page: true
            },
            {
                id: "nuit", icone: "nuit", titre: Langue.tr("Éclairage nocturne"),
                coche: Nuit.actif, basculer: Nuit.basculer
            },
            {
                id: "sombre", icone: "sombre", titre: Langue.tr("Style sombre"),
                coche: Theme.styleSombre, basculer: Theme.basculerStyleSombre
            },
            {
                id: "deranger", icone: "deranger", titre: Langue.tr("Ne pas déranger"),
                coche: Notifs.nePasDeranger, basculer: Notifs.basculerNePasDeranger
            },
            {
                id: "avion", icone: "avion", titre: Langue.tr("Mode avion"),
                coche: Reseau.avion, basculer: Reseau.basculerAvion
            },
            {
                id: "antiveille", icone: "antiveille", titre: Langue.tr("Anti-veille"),
                sousTitre: AntiVeille.sousTitre,
                coche: AntiVeille.actif, basculer: AntiVeille.basculer, page: true
            }
        ]
    }
}
