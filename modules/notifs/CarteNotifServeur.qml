import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs
import qs.services

// Carte pour une notification reçue par le serveur freedesktop
CarteNotif {
    id: root
    property Notification notif

    readonly property var entree: notif?.desktopEntry ? DesktopEntries.byId(notif.desktopEntry) : null

    icone: notif?.image || notif?.appIcon || entree?.icon || ""
    appli: notif?.appName || entree?.name || "Notification"
    // Notifs.minute : recalcul de « il y a … » chaque minute
    quand: Notifs.minute >= 0 ? Notifs.ilYA(notif?.id) : ""
    titre: notif?.summary ?? ""
    corps: notif?.body ?? ""
    urgente: notif ? Notifs.critique(notif) : false
    actions: (notif?.actions ?? []).filter(a => a.identifier !== "default").map(a => ({
        texte: a.text,
        invoquer: () => a.invoke()
    }))

    onFermer: notif.dismiss()
    onActiver: {
        const defaut = notif.actions.find(a => a.identifier === "default");
        if (defaut)
            defaut.invoke();
        Etat.fermer();
        if (!notif.resident)
            notif.dismiss();
    }
}
