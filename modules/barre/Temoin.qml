import QtQuick
import qs
import qs.services
import qs.composants

// Témoin de confidentialité : micro, caméra ou partage d'écran en cours (orange, comme GNOME)
Rectangle {
    visible: Audio.temoin !== ""
    width: 21
    height: 21
    radius: height / 2
    color: Theme.temoinFond
    Icone {
        anchors.centerIn: parent
        nom: Audio.temoin || "micro"
        taille: 13
        couleur: Theme.temoin
    }
}
