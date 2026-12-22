import QtQuick
import qs

// Réglage à deux ou trois choix visibles : [{ id, nom }], `cle` est son nom dans Config
LigneBloc {
    id: root
    property string cle
    property var choix: []
    Segments {
        choix: root.choix
        valeur: Config[root.cle]
        onChoisi: id => Config[root.cle] = id
    }
}
