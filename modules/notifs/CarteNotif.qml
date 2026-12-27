import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Carte d'une notification (bulle ou panneau des non lues).
// La croix est toujours là, sans attendre le survol. Urgente : fond accent, texte blanc.
Rectangle {
    id: root

    property string icone          // icône d'appli (thème Papirus) ou chemin d'image
    property string iconeShell     // à défaut, icône symbolique du shell
    property string appli
    property string quand
    property string titre
    property string corps
    property bool urgente: false
    property bool fermable: true
    // [{ texte, invoquer: function }]
    property var actions: []
    property bool bulle: false

    signal fermer
    signal activer

    readonly property color avantPlan: urgente ? Theme.surAccent : Theme.texte
    readonly property color avantPlanDiscret: urgente ? Theme.alpha(Theme.surAccent, 0.85) : Theme.texteDiscret

    implicitHeight: contenu.implicitHeight + 2 * Theme.espace.m + 2
    radius: bulle ? Theme.arrondi.panneau : Theme.arrondi.fenetre
    color: urgente ? Theme.urgent : bulle ? Theme.panneau : Theme.carte
    border.width: bulle && !urgente ? 1 : 0
    border.color: Theme.panneauBordure

    TapHandler {
        onTapped: root.activer()
    }

    Row {
        id: contenu
        x: Theme.espace.m
        y: Theme.espace.m + 1
        width: parent.width - 2 * Theme.espace.m
        spacing: Theme.espace.m

        // Icône : appli (Papirus) en 32, ou symbole du shell dans un rond
        Item {
            width: 32
            height: 32
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                visible: root.iconeShell !== ""
                color: root.urgente ? Qt.rgba(1, 1, 1, 0.2) : Theme.bouton
                Icone {
                    anchors.centerIn: parent
                    nom: root.iconeShell
                    couleur: root.avantPlan
                }
            }
            IconImage {
                anchors.fill: parent
                visible: root.iconeShell === ""
                source: root.icone.startsWith("file:") || root.icone.startsWith("image:") ? root.icone : Icones.chemin(root.icone || "dialog-information", "dialog-information")
                asynchronous: true
            }
        }

        Column {
            width: parent.width - 32 - Theme.espace.m - (root.fermable ? 35 : 0)
            spacing: 2

            Row {
                width: parent.width
                spacing: 6
                Texte {
                    text: root.appli
                    font.pixelSize: Theme.taille.secondaire
                    color: root.avantPlanDiscret
                    width: Math.min(implicitWidth, parent.width - quandTexte.width - 12)
                }
                Texte {
                    id: quandTexte
                    text: root.quand !== "" ? "·  " + root.quand : ""
                    font.pixelSize: Theme.taille.secondaire
                    color: root.avantPlanDiscret
                }
            }
            Texte {
                width: parent.width
                text: root.titre
                font.weight: Theme.poidsFort
                color: root.avantPlan
            }
            Text {
                width: parent.width
                visible: text !== ""
                // Gras et liens, mais pas d'image : Qt irait la chercher, même sur le réseau. Le second passage prend les balises coupées.
                text: root.corps.replace(/<\s*\/?\s*img[^>]*>/gi, "").replace(/<(?=\s*\/?\s*img)/gi, "&lt;")
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: root.bulle ? 3 : 4
                elide: Text.ElideRight
                color: root.avantPlan
                linkColor: root.avantPlan
                font.family: Theme.police
                font.pixelSize: Theme.taille.courant
                onLinkActivated: lien => Qt.openUrlExternally(lien)
            }
            Flow {
                visible: root.actions.length > 0
                width: parent.width
                spacing: Theme.espace.s
                topPadding: Theme.espace.s
                Repeater {
                    model: root.actions
                    Bouton {
                        required property var modelData
                        height: 32
                        leftPadding: Theme.espace.l
                        rightPadding: Theme.espace.l
                        fond: root.urgente ? "#FFFFFF" : Theme.bouton
                        fondSurvol: root.urgente ? Qt.rgba(0, 0, 0, 0.06) : Theme.survol
                        onClicked: modelData.invoquer()
                        contentItem: Texte {
                            text: modelData.texte
                            font.weight: Theme.poidsFort
                            color: root.urgente ? Theme.urgent : Theme.texte
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }
        }
    }

    BoutonRond {
        visible: root.fermable
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Theme.espace.s + 1
        implicitWidth: 28
        implicitHeight: 28
        fond: root.urgente ? Qt.rgba(1, 1, 1, 0.2) : Theme.bouton
        couleur: root.avantPlan
        icone: "fermer"
        Accessible.name: Langue.tr("Fermer la notification")
        onClicked: root.fermer()
    }
}
