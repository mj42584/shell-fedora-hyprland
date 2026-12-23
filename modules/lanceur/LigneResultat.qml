import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.composants

// Ligne de résultat du lanceur ; active = fond accent
MouseArea {
    id: root

    property bool actif: false
    property string icone
    property int tailleIcone: 32
    property string titre
    property string sousTitre
    // Au lieu de l'icône : une icône du shell (Icone) ou un caractère
    property string symbole
    property string glyphe
    property string role: "Ouvrir"
    // Chemin d'une image à montrer en miniature (rubrique Wallpaper) au lieu de l'icône
    property string miniature
    // Position de la souris dans la ligne : le lanceur ne la suit que si elle a vraiment bougé
    signal survole(real sx, real sy)

    height: 52
    hoverEnabled: true
    onPositionChanged: souris => survole(souris.x, souris.y)

    readonly property color avantPlan: actif ? Theme.surAccent : Theme.texte

    Rectangle {
        anchors.fill: parent
        radius: Theme.interieur(Theme.arrondi.panneau, 8)
        color: root.actif ? Theme.accent : "transparent"
    }

    IconImage {
        id: image
        visible: root.miniature === "" && root.symbole === "" && root.glyphe === ""
        x: 16 + (32 - root.tailleIcone) / 2
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: root.tailleIcone
        source: root.icone.startsWith("/") ? root.icone : Quickshell.iconPath(root.icone, "application-x-executable")
        asynchronous: true
    }

    Icone {
        visible: root.symbole !== ""
        x: 16 + (32 - taille) / 2
        anchors.verticalCenter: parent.verticalCenter
        nom: root.symbole
        taille: 20
        couleur: root.avantPlan
    }
    Text {
        visible: root.glyphe !== ""
        x: 16
        width: 32
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyphe
        font.pixelSize: 24
        color: root.avantPlan
    }

    // Miniature recadrée au carré ; arrondi concentrique : ligne (12) − 6 de marge
    ClippingRectangle {
        visible: root.miniature !== ""
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        radius: Theme.interieur(Theme.interieur(Theme.arrondi.panneau, 8), 6)
        color: Theme.inactif
        Image {
            anchors.fill: parent
            source: root.miniature ? "file://" + root.miniature : ""
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 16 + 32 + 14
        anchors.right: indication.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        Texte {
            width: parent.width
            text: root.titre
            font.pixelSize: Theme.taille.libelle
            font.weight: Theme.poidsFort
            color: root.avantPlan
        }
        Texte {
            width: parent.width
            visible: text !== ""
            text: root.sousTitre
            font.pixelSize: Theme.taille.secondaire
            color: root.actif ? Theme.alpha(Theme.surAccent, 0.85) : Theme.texteSecondaire
        }
    }

    Texte {
        id: indication
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: root.actif
        text: "↵ " + root.role
        font.pixelSize: Theme.taille.secondaire
        color: root.avantPlan
    }
}
