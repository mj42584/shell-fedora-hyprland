import QtQuick
import QtQuick.Templates as T
import qs
import qs.composants

// Réglage chiffré, avec sa valeur à droite : `cle` est son nom dans Config
LigneBloc {
    id: root
    property string cle
    property int min
    property int max
    property int pas: 1
    property string unite
    Curseur {
        anchors.verticalCenter: parent.verticalCenter
        width: 200
        // La molette fait défiler la page
        molette: false
        from: root.min
        to: root.max
        stepSize: root.pas
        snapMode: T.Slider.SnapAlways
        value: Config[root.cle]
        Accessible.name: root.titre
        onMoved: Config[root.cle] = Math.round(value)
    }
    Texte {
        anchors.verticalCenter: parent.verticalCenter
        width: 54
        horizontalAlignment: Text.AlignRight
        text: Config[root.cle] + " " + root.unite
        color: Theme.texteSecondaire
    }
}
