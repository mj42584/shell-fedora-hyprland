import QtQuick
import qs

// Bloc de lignes de la fenêtre : fond carte, lignes séparées par un trait (voir LigneBloc)
Rectangle {
    default property alias lignes: colonne.data
    width: parent.width
    height: colonne.height
    radius: Theme.interieur(Theme.arrondi.panneau, Theme.espace.s)
    color: Theme.carte
    Column {
        id: colonne
        width: parent.width
    }
}
