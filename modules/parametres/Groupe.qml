import QtQuick
import qs
import qs.composants

// Titre facultatif, puis un bloc de lignes
Column {
    id: root
    property string titre
    default property alias lignes: bloc.lignes

    width: parent.width
    spacing: 10
    Texte {
        visible: root.titre !== ""
        text: root.titre
        font.weight: Theme.poidsFort
    }
    Bloc {
        id: bloc
    }
}
