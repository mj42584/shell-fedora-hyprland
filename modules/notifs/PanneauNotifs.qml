import QtQuick
import QtQuick.Templates as T
import qs
import qs.services
import qs.composants

// Sous l'heure : lecture en cours, notifications non lues (défilantes) + calendrier.
// L'ouvrir éteint le point de notification.
// Compact (onglet Notifications de la pastille, 400 px) : la liste puis le calendrier, l'un sous l'autre.
Item {
    id: root

    property bool actif: false
    property bool compact: false
    onActifChanged: {
        if (actif) {
            Notifs.marquerVues();
            calendrier.revenir();
        }
    }

    implicitWidth: compact ? Theme.centre.largeur : 720
    implicitHeight: compact ? calendrier.y + calendrier.implicitHeight + Theme.centre.marge : Math.max(colonneNotifs.implicitHeight, calendrier.implicitHeight) + 2 * Theme.espace.l

    // ---- Non lues ----
    Column {
        id: colonneNotifs
        x: root.compact ? Theme.centre.marge : Theme.espace.l
        y: root.compact ? Theme.espace.m : Theme.espace.l
        width: root.compact ? root.width - 2 * Theme.centre.marge : 391
        spacing: Theme.espace.s

        // Lecture en cours (MPRIS), au-dessus des notifications, comme GNOME
        CarteMedia {
            width: parent.width
        }

        Item {
            width: parent.width
            height: 32
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                Texte {
                    text: "Notifications"
                    font.pixelSize: Theme.taille.libelle
                    font.weight: Theme.poidsFort
                }
                Texte {
                    readonly property int n: Notifs.liste.length + (Energie.critique ? 1 : 0)
                    text: n > 0 ? " · " + n + (n > 1 ? " non lues" : " non lue") : ""
                    font.pixelSize: Theme.taille.libelle
                    color: Theme.texteSecondaire
                }
            }
            Bouton {
                anchors.right: parent.right
                height: 32
                leftPadding: Theme.espace.l
                rightPadding: Theme.espace.l
                fond: Theme.bouton
                visible: Notifs.liste.some(n => !Notifs.critique(n))
                onClicked: Notifs.toutEffacer()
                contentItem: Texte {
                    text: "Tout effacer"
                }
            }
        }

        ListView {
            id: liste
            width: parent.width
            height: root.compact ? 208 : count === 0 ? 120 : Math.min(contentHeight, 470)
            clip: true
            spacing: Theme.espace.s
            boundsBehavior: Flickable.StopAtBounds
            // L'alerte batterie, puis les critiques (épinglées), puis les autres
            model: (Energie.critique ? ["batterie"] : []).concat(Notifs.liste.filter(n => Notifs.critique(n))).concat(Notifs.liste.filter(n => !Notifs.critique(n)))
            T.ScrollBar.vertical: BarreDefilement {}

            delegate: Loader {
                required property var modelData
                width: liste.width - 10
                sourceComponent: modelData === "batterie" ? carteBatterie : carteNotif
                property var notif: modelData
            }

            Texte {
                visible: liste.count === 0
                width: parent.width
                height: 120
                horizontalAlignment: Text.AlignHCenter
                text: "Aucune notification"
                color: Theme.texteDiscret
            }
        }

        Item {
            visible: !root.compact
            width: parent.width
            height: 40
            Texte {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: "Ne pas déranger"
            }
            Interrupteur {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Notifs.nePasDeranger
                onToggled: Notifs.basculerNePasDeranger()
            }
        }
    }

    Rectangle {
        x: root.compact ? colonneNotifs.x : colonneNotifs.x + colonneNotifs.width + Theme.espace.l
        y: root.compact ? colonneNotifs.y + colonneNotifs.height + Theme.espace.xs : Theme.espace.l
        width: root.compact ? colonneNotifs.width : 1
        height: root.compact ? 1 : parent.height - 2 * Theme.espace.l
        color: Theme.separateur
    }

    Calendrier {
        id: calendrier
        compact: root.compact
        width: root.compact ? colonneNotifs.width : 7 * 37.5
        x: root.compact ? colonneNotifs.x : parent.width - width - Theme.espace.l
        y: root.compact ? colonneNotifs.y + colonneNotifs.height + Theme.espace.s + 1 : Theme.espace.l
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
