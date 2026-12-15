import QtQuick
import qs
import qs.services
import qs.composants

// Contenu de l'écran de verrouillage (un par écran) :
// date, heure 120 px, avatar, champ mot de passe, erreur ; en bas : notifications, clavier, Wi-Fi, batterie, éteindre.
Item {
    id: root

    property var verrou

    Image {
        anchors.fill: parent
        source: Theme.fondEcran.startsWith("/") ? "file://" + Theme.fondEcran : Theme.fondEcran
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    // Voile pour la lisibilité
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        spacing: 0

        Texte {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Horloge.dateLongue
            font.pixelSize: Theme.taille.libelle
            font.weight: Theme.poidsFort
            color: Qt.rgba(1, 1, 1, 0.85)
        }
        Texte {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Horloge.heure
            font.pixelSize: Theme.taille.verrou
            font.weight: Theme.poidsFort
            color: "#FFFFFF"
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.58
        spacing: Theme.espace.m

        Avatar {
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Texte {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Utilisateur.nom
            font.pixelSize: Theme.taille.libelle
            font.weight: Theme.poidsFort
            color: "#FFFFFF"
        }
        ChampMotDePasse {
            id: champ
            anchors.horizontalCenter: parent.horizontalCenter
            fond: Qt.rgba(0.09, 0.14, 0.17, 0.85)
            occupe: root.verrou.verification
            onValide: {
                root.verrou.motDePasse = texte;
                texte = "";
                root.verrou.deverrouiller();
            }
            Component.onCompleted: champ.champ.forceActiveFocus()
        }
        Texte {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.verrou.erreur || (root.verrou.verification ? "Vérification…" : "Entrée pour déverrouiller")
            font.pixelSize: Theme.taille.secondaire
            font.weight: root.verrou.erreur ? Theme.poidsFort : Theme.poidsNormal
            color: root.verrou.erreur ? "#FF7B72" : Qt.rgba(1, 1, 1, 0.8)
        }
    }

    // Bas gauche : notifications reçues
    Rectangle {
        visible: Notifs.liste.length > 0
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 24
        width: ligneNotifs.implicitWidth + 32
        height: 32
        radius: height / 2
        color: Qt.rgba(0.09, 0.14, 0.17, 0.75)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.1)
        Row {
            id: ligneNotifs
            anchors.centerIn: parent
            spacing: 8
            Icone {
                anchors.verticalCenter: parent.verticalCenter
                nom: "bulle"
                taille: 14
                couleur: "#FFFFFF"
            }
            Texte {
                text: Notifs.liste.length + (Notifs.liste.length > 1 ? " notifications" : " notification")
                color: "#FFFFFF"
            }
        }
    }

    // Bas droite : clavier, Wi-Fi, batterie, éteindre
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        spacing: 16

        Texte {
            anchors.verticalCenter: parent.verticalCenter
            visible: Niri.disposition !== ""
            text: Niri.disposition
            color: "#FFFFFF"
        }
        Icone {
            anchors.verticalCenter: parent.verticalCenter
            nom: Reseau.icone
            couleur: "#FFFFFF"
            visible: Reseau.wifiActive || Reseau.filaire
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: Energie.presente
            spacing: 6
            IconeBatterie {
                anchors.verticalCenter: parent.verticalCenter
                niveau: Energie.niveau
                enCharge: Energie.enCharge
                couleur: "#FFFFFF"
            }
            Texte {
                text: Energie.pourcent + " %"
                color: "#FFFFFF"
            }
        }
        BoutonRond {
            id: boutonEteindre
            fond: Qt.rgba(0.09, 0.14, 0.17, 0.75)
            icone: "eteindre"
            Accessible.name: "Éteindre"
            onClicked: menuEteindre.visible = !menuEteindre.visible
        }
    }

    // Menu Éteindre de l'écran verrouillé
    Rectangle {
        id: menuEteindre
        visible: false
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 24
        anchors.bottomMargin: 72
        width: 220
        height: colonneMenu.implicitHeight + 16
        radius: Theme.arrondi.bloc
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        Column {
            id: colonneMenu
            x: 8
            y: 8
            width: parent.width - 16
            Repeater {
                model: [["Mettre en veille", "suspend"], ["Redémarrer", "reboot"], ["Éteindre", "poweroff"]]
                Bouton {
                    required property var modelData
                    width: colonneMenu.width
                    height: 36
                    arrondi: Theme.interieur(Theme.arrondi.bloc, 8)
                    leftPadding: 12
                    onClicked: {
                        menuEteindre.visible = false;
                        Etat.lancer(["systemctl", modelData[1]]);
                    }
                    contentItem: Texte {
                        text: modelData[0]
                    }
                }
            }
        }
    }
}
