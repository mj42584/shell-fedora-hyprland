import QtQuick
import qs

Text {
    // Noms de Wi-Fi, titres de fenêtres, textes copiés… : jamais lus comme du HTML
    textFormat: Text.PlainText
    color: Theme.texte
    font.family: Theme.police
    font.pixelSize: Theme.taille.courant
    font.weight: Theme.poidsNormal
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
