import QtQuick
import qs
import qs.services
import qs.composants

// Pilule d'état : Wi-Fi, son, batterie + pourcentage. Survol 400 ms → centre de contrôle (pas de clic).
Bouton {
    id: root
    property bool ouvert: false

    height: 22
    leftPadding: 10
    rightPadding: 10
    fond: ouvert ? Theme.zoneOuverte : "transparent"
    fondSurvol: Theme.zoneSurvol
    Accessible.name: "Centre de contrôle"
    focusPolicy: Qt.NoFocus

    contentItem: Row {
        spacing: Theme.espace.s + 2
        Icone {
            anchors.verticalCenter: parent.verticalCenter
            nom: Reseau.icone
            taille: 14
            visible: Reseau.wifiActive || Reseau.filaire
        }
        Icone {
            anchors.verticalCenter: parent.verticalCenter
            nom: "avion"
            taille: 14
            visible: Reseau.avion
        }
        Icone {
            anchors.verticalCenter: parent.verticalCenter
            nom: Audio.icone
            taille: 14
        }
        Row {
            visible: Energie.presente
            spacing: 5
            anchors.verticalCenter: parent.verticalCenter
            IconeBatterie {
                anchors.verticalCenter: parent.verticalCenter
                niveau: Energie.niveau
                enCharge: Energie.enCharge
            }
            Texte {
                anchors.verticalCenter: parent.verticalCenter
                text: Energie.pourcent + " %"
            }
        }
    }
}
