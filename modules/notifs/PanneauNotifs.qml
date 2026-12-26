import QtQuick
import qs
import qs.services
import qs.composants

// Page Notifications de la pastille : les non lues (défilantes, un fondu en haut et en bas montre la suite), puis le calendrier.
// L'ouvrir éteint le point de notification.
Item {
    id: root

    property bool actif: false
    onActifChanged: {
        if (actif) {
            Notifs.marquerVues();
            calendrier.revenir();
        }
    }

    implicitHeight: calendrier.y + calendrier.implicitHeight + Theme.centre.marge

    // ---- Non lues ----
    Column {
        id: colonneNotifs
        x: Theme.centre.marge
        y: Theme.espace.m
        width: root.width - 2 * Theme.centre.marge
        spacing: Theme.espace.s

        Item {
            width: parent.width
            height: 28
            Texte {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: Langue.tr("Notifications")
                font.pixelSize: Theme.taille.libelle
                font.weight: Theme.poidsFort
            }
            Bouton {
                anchors.right: parent.right
                height: 28
                leftPadding: Theme.espace.m
                rightPadding: Theme.espace.m
                fond: Theme.bouton
                visible: Notifs.liste.some(n => !Notifs.critique(n))
                onClicked: Notifs.toutEffacer()
                contentItem: Texte {
                    text: Langue.tr("Tout effacer")
                    font.pixelSize: Theme.taille.secondaire
                    font.weight: Theme.poidsFort
                }
            }
        }

        ListView {
            id: liste
            width: parent.width
            // Trois cartes au plus sans défiler
            height: count === 0 ? 56 : Math.min(contentHeight, 250)
            clip: true
            spacing: Theme.espace.s
            boundsBehavior: Flickable.StopAtBounds
            // L'alerte batterie, puis les critiques (épinglées), puis les autres
            model: (Energie.critique ? ["batterie"] : []).concat(Notifs.liste.filter(n => Notifs.critique(n))).concat(Notifs.liste.filter(n => !Notifs.critique(n)))

            // Fondus de 24 px : il reste des notifications au-dessus / en dessous
            Rectangle {
                visible: !liste.atYBeginning
                width: parent.width
                height: 24
                z: 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.panneau }
                    GradientStop { position: 1; color: Theme.alpha(Theme.panneau, 0) }
                }
            }
            Rectangle {
                visible: !liste.atYEnd
                y: parent.height - height
                width: parent.width
                height: 24
                z: 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.alpha(Theme.panneau, 0) }
                    GradientStop { position: 1; color: Theme.panneau }
                }
            }

            delegate: Loader {
                required property var modelData
                width: liste.width
                sourceComponent: modelData === "batterie" ? carteBatterie : carteNotif
                property var notif: modelData
            }

            Texte {
                visible: liste.count === 0
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Langue.tr("Rien de nouveau")
                color: Theme.texteDiscret
            }
        }
    }

    Rectangle {
        x: colonneNotifs.x
        y: colonneNotifs.y + colonneNotifs.height + Theme.espace.m
        width: colonneNotifs.width
        height: 1
        color: Theme.separateur
    }

    Calendrier {
        id: calendrier
        width: colonneNotifs.width
        x: colonneNotifs.x
        y: colonneNotifs.y + colonneNotifs.height + 2 * Theme.espace.m + 1 - Theme.espace.xs
    }

    Component {
        id: carteNotif
        CarteNotifServeur {
            notif: parent.notif
        }
    }
    Component {
        id: carteBatterie
        CarteBatterie {}
    }
}
