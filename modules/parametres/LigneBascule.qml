import QtQuick
import qs
import qs.composants

// Réglage oui / non : `cle` est son nom dans Config
LigneBloc {
    id: root
    property string cle
    Interrupteur {
        checked: Config[root.cle]
        Accessible.name: root.titre
        onToggled: {
            Config[root.cle] = checked;
            // Le clic casse la liaison : on la remet
            checked = Qt.binding(() => Config[root.cle]);
        }
    }
}
