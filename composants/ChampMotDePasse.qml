import QtQuick
import QtQuick.Templates as T
import qs

// Champ mot de passe en pilule, avec bouton accent optionnel (verrouillage, connexion, mot de passe Wi-Fi)
Rectangle {
    id: root

    property alias texte: champ.text
    property alias champ: champ
    property bool avecBouton: true
    property bool occupe: false
    property color fond: Theme.shellClair ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.10)
    signal valide

    implicitWidth: 320
    implicitHeight: 46
    radius: height / 2
    color: fond
    border.width: champ.activeFocus ? 2 : 1
    border.color: champ.activeFocus ? Theme.accent : Theme.panneauBordure

    T.TextField {
        id: champ
        anchors.left: parent.left
        anchors.leftMargin: 22
        anchors.right: root.avecBouton ? bouton.left : parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        echoMode: TextInput.Password
        passwordCharacter: "●"
        color: Theme.texte
        placeholderText: "Mot de passe"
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

    Rectangle {
        id: bouton
        visible: root.avecBouton
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: height / 2
        color: zone.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
        opacity: root.occupe ? 0.6 : 1
        Icone {
            anchors.centerIn: parent
            nom: "fleche"
            couleur: Theme.surAccent
        }
        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.valide()
        }
    }
}
