import QtQuick
import Quickshell.Wayland
import qs
import qs.services

// Fenêtres ouvertes, par leur titre ou leur appli
Source {
    id: root
    cle: "chercherFenetres"
    nom: Langue.tr("Fenêtres ouvertes")
    description: Langue.tr("Aller à une fenêtre par son titre")
    resultats: q.length < 2 ? [] : ToplevelManager.toplevels.values.filter(t => !Compositeur.compagnon(t)).map(t => ({ t: t, appli: Dock.entreeDe(t.appId) }))
        .filter(x => plat(x.t.title).includes(q) || plat(x.appli?.name).includes(q)).slice(0, 5)
        .map(x => ({ titre: x.t.title || x.appli?.name || x.t.appId, sousTitre: x.appli?.name ?? x.t.appId, icone: x.appli?.icon || x.t.appId, role: Langue.tr("Y aller"), action: () => {
            attente.cible = x.t;
            attente.restart();
        } }))
    // Le lanceur doit d'abord avoir rendu le clavier, sinon le compositeur revient à la fenêtre d'avant
    Timer {
        id: attente
        property var cible: null
        interval: 250
        onTriggered: if (cible) Compositeur.activer(cible)
    }
}
