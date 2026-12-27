import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs
import qs.services

// Carte pour une notification reçue par le serveur freedesktop
CarteNotif {
    id: root
    property Notification notif
    signal ranger

    readonly property var entree: notif?.desktopEntry ? DesktopEntries.byId(notif.desktopEntry) : null

    icone: notif?.image || notif?.appIcon || entree?.icon || ""
    appli: notif?.appName || entree?.name || Langue.tr("Notification")
    // Notifs.minute : recalcul de « il y a … » chaque minute
    quand: Notifs.minute >= 0 ? Notifs.ilYA(notif?.id) : ""
    titre: notif?.summary ?? ""
    corps: notif?.body ?? ""
    urgente: notif ? Notifs.critique(notif) : false
    actions: (notif?.actions ?? []).filter(a => a.identifier !== "default").map(a => ({
        texte: a.text,
        invoquer: () => a.invoke()
    }))

    // Une bulle urgente se range dans la pastille ; le reste s'efface
    onFermer: bulle && urgente ? ranger() : notif.dismiss()
    onActiver: {
        const defaut = notif.actions.find(a => a.identifier === "default");
        if (defaut)
            defaut.invoke();
        // Comme GNOME : la fenêtre de l'appli passe au premier plan, même sans action par défaut
        // (les compositeurs ignorent souvent la demande d'activation venue de l'appli elle-même)
        const ids = [notif.desktopEntry, notif.appName, entree?.name].filter(x => x).map(x => x.toLowerCase());
        const fenetre = ToplevelManager.toplevels.values.find(t => ids.includes((t.appId ?? "").toLowerCase()));
        if (fenetre)
            Compositeur.activer(fenetre);
        Etat.fermer();
        if (!notif.resident)
            notif.dismiss();
    }
}
