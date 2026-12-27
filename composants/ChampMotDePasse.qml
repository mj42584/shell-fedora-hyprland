import QtQuick
import QtQuick.Templates as T
import qs

// Champ mot de passe en pilule (connexion, mot de passe Wi-Fi), avec l'œil pour voir le mot de passe ;
// à la connexion, il a aussi le marqueur Verr. Maj et le bouton accent
Rectangle {
    id: root

    property alias texte: champ.text
    property alias champ: champ
    property bool avecBouton: true
    // Faux : un champ de texte ordinaire (nom d'un réseau masqué)
    property bool secret: true
    property bool occupe: false
    property bool majuscules: false
    property bool enErreur: false
    property bool revele: false
    property color fond: Theme.shellClair ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.10)
    signal valide

    implicitWidth: 320
    implicitHeight: 46
    radius: height / 2
    color: fond
    border.width: champ.activeFocus && !avecBouton ? 2 : 1
    border.color: enErreur ? Theme.erreur : champ.activeFocus && !avecBouton ? Theme.accent : Theme.panneauBordure

    T.TextField {
        id: champ
        anchors.left: parent.left
        anchors.leftMargin: 22
        anchors.right: outils.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        echoMode: root.revele || !root.secret ? TextInput.Normal : TextInput.Password
        passwordCharacter: "●"
        color: Theme.texte
        placeholderText: Langue.tr("Mot de passe")
        placeholderTextColor: Theme.texteDiscret
        selectionColor: Theme.accent
        selectedTextColor: Theme.surAccent
        font.family: Theme.police
        font.pixelSize: Theme.taille.libelle
        enabled: !root.occupe
        onAccepted: root.valide()

        // Les gabarits (Templates) ne dessinent pas le texte indicatif
        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: champ.text === "" && champ.preeditText === ""
            text: champ.placeholderText
            color: champ.placeholderTextColor
            font: champ.font
        }
    }

    Row {
        id: outils
        anchors.right: parent.right
        anchors.rightMargin: (root.height - height) / 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Icone {
            visible: root.majuscules
            anchors.verticalCenter: parent.verticalCenter
            nom: "majuscules"
            couleur: Theme.temoin
            Accessible.role: Accessible.Indicator
            Accessible.name: Langue.tr("Verrouillage majuscules activé")
        }
        BoutonRond {
            visible: root.secret
            anchors.verticalCenter: parent.verticalCenter
            fond: "transparent"
            icone: root.revele ? "oeil-barre" : "oeil"
            Accessible.name: root.revele ? Langue.tr("Masquer le mot de passe") : Langue.tr("Afficher le mot de passe")
            onClicked: {
                root.revele = !root.revele;
                champ.forceActiveFocus();
            }
        }
        BoutonRond {
            visible: root.avecBouton
            implicitWidth: 40
            implicitHeight: 40
            opacity: root.occupe ? 0.6 : 1
            fond: Theme.accent
            fondSurvol: Qt.rgba(1, 1, 1, 0.1)
            couleur: Theme.surAccent
            icone: "fleche"
            Accessible.name: Langue.tr("Se connecter")
            onClicked: root.valide()
        }
    }
}
