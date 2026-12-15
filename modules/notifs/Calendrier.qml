import QtQuick
import qs
import qs.services
import qs.composants

// Calendrier du mois (lundi en premier), aujourd'hui en accent
Column {
    id: root

    property date mois: new Date(Horloge.maintenant.getFullYear(), Horloge.maintenant.getMonth(), 1)
    function revenir() {
        mois = new Date(Horloge.maintenant.getFullYear(), Horloge.maintenant.getMonth(), 1);
    }
    function decaler(n) {
        mois = new Date(mois.getFullYear(), mois.getMonth() + n, 1);
    }

    readonly property var jours: {
        const debut = (mois.getDay() + 6) % 7;   // 0 = lundi
        const premier = new Date(mois.getFullYear(), mois.getMonth(), 1 - debut);
        const r = [];
        // 5 semaines, ou 6 si le mois déborde
        const total = debut + new Date(mois.getFullYear(), mois.getMonth() + 1, 0).getDate() > 35 ? 42 : 35;
        for (let i = 0; i < total; i++)
            r.push(new Date(premier.getFullYear(), premier.getMonth(), premier.getDate() + i));
        return r;
    }

    // Compact : dans l'onglet Notifications de la pastille (cases plus basses, sans le bloc « Aujourd'hui »)
    property bool compact: false
    readonly property real largeurCase: width / 7

    width: 7 * 37.5
    spacing: Theme.espace.s

    Item {
        width: parent.width
        height: 32
        Texte {
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: {
                const s = root.mois.toLocaleDateString(Horloge.fr, "MMMM yyyy");
                return s.charAt(0).toUpperCase() + s.slice(1);
            }
            font.pixelSize: Theme.taille.libelle
            font.weight: Theme.poidsFort
        }
        Row {
            anchors.right: parent.right
            BoutonRond {
                implicitWidth: 32
                implicitHeight: 32
                fond: "transparent"
                icone: "pan-start"
                tailleIcone: 14
                Accessible.name: "Mois précédent"
                onClicked: root.decaler(-1)
            }
            BoutonRond {
                implicitWidth: 32
                implicitHeight: 32
                fond: "transparent"
                icone: "droite"
                tailleIcone: 14
                Accessible.name: "Mois suivant"
                onClicked: root.decaler(1)
            }
        }
    }

    Grid {
        columns: 7
        Repeater {
            model: ["L", "M", "M", "J", "V", "S", "D"]
            Texte {
                required property string modelData
                width: root.largeurCase
                height: root.compact ? 24 : 32
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                font.pixelSize: Theme.taille.secondaire
                font.weight: Theme.poidsFort
                color: Theme.texteSecondaire
            }
        }
        Repeater {
            model: root.jours
            Item {
                required property date modelData
                readonly property bool aujourdhui: modelData.toDateString() === Horloge.maintenant.toDateString()
                readonly property bool horsMois: modelData.getMonth() !== root.mois.getMonth()
                width: root.largeurCase
                height: root.compact ? 30 : 38
                Rectangle {
                    anchors.centerIn: parent
                    width: root.compact ? 28 : 32
                    height: width
                    radius: width / 2
                    color: parent.aujourdhui ? Theme.accent : "transparent"
                }
                Texte {
                    anchors.centerIn: parent
                    text: parent.modelData.getDate()
                    font.weight: parent.aujourdhui ? Theme.poidsFort : Theme.poidsNormal
                    color: parent.aujourdhui ? Theme.surAccent : parent.horsMois ? Theme.texteDiscret : Theme.texte
                }
            }
        }
    }

    Rectangle {
        visible: !root.compact
        width: parent.width
        height: 56
        radius: Theme.interieur(Theme.arrondi.panneau, Theme.espace.l)
        color: Theme.carte
        Column {
            anchors.left: parent.left
            anchors.leftMargin: Theme.espace.m
            anchors.verticalCenter: parent.verticalCenter
            Texte {
                text: "Aujourd’hui"
                font.pixelSize: Theme.taille.secondaire
                color: Theme.texteSecondaire
            }
            Texte {
                text: "Aucun événement"
            }
        }
    }
}
