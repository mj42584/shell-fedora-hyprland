import QtQuick
import QtQuick.Templates as T
import qs
import qs.composants

// Page de la fenêtre des paramètres : colonne défilante, qui suit l'élément qui a le focus au clavier
Flickable {
    id: root
    default property alias contenu: colonne.data

    contentHeight: colonne.height + 40
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    T.ScrollBar.vertical: BarreDefilement {}

    readonly property Item focalise: Window.activeFocusItem
    onFocaliseChanged: {
        let p = focalise;
        while (p && p !== colonne)
            p = p.parent;
        if (!p)
            return;
        const haut = focalise.mapToItem(colonne, 0, 0).y;
        contentY = Math.max(0, Math.min(Math.max(contentY, haut + focalise.height + 24 - height), haut - 8));
    }

    Column {
        id: colonne
        x: 32
        y: Theme.espace.s
        width: root.width - 64
        spacing: Theme.espace.xl
    }
}
