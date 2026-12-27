pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs

// Serveur de notifications freedesktop.
// - Normale : bulle de quelques secondes, puis rangée dans les non lues (point accent).
// - Critique : bulle accent qui reste jusqu'à sa fermeture par l'appli ; sa croix la range dans la pastille (point allumé) ; passe outre « Ne pas déranger ».
// - Batterie faible (20 %) : notification ordinaire, retirée au branchement du chargeur.
// - Batterie critique : alerte interne, tant que le chargeur n'est pas branché.
Singleton {
    id: root

    readonly property bool nePasDeranger: Config.nePasDeranger
    function basculerNePasDeranger() {
        Config.nePasDeranger = !Config.nePasDeranger;
    }

    // Non lues (les plus récentes d'abord)
    readonly property var liste: serveur.trackedNotifications.values.slice().reverse()
    // Bulles affichées (ids)
    property var bulles: []
    // Heure de réception, par id
    property var recues: ({})
    // Dernière ouverture du panneau des non lues : le point s'éteint
    property real vuesA: 0

    // Gardés (en JSON) quand le shell se recharge ; les notifications aussi (keepOnReload)
    PersistentProperties {
        id: persistant
        reloadableId: "notifs"
        property string etat: ""
        onReloaded: {
            const e = JSON.parse(etat || "{}");
            root.bulles = e.bulles ?? [];
            root.recues = e.recues ?? {};
            root.vuesA = e.vuesA ?? 0;
        }
    }
    function sauver() {
        persistant.etat = JSON.stringify({ bulles: bulles, recues: recues, vuesA: vuesA });
    }
    onBullesChanged: sauver()
    onRecuesChanged: sauver()
    onVuesAChanged: sauver()

    // Allumé pour les nouvelles, et tant qu'une urgence n'est pas réglée
    readonly property bool point: Energie.critique || liste.some(n => !bulles.includes(n.id) && (critique(n) || (recues[n.id] ?? 0) > vuesA))

    // Bulle de batterie rangée par sa croix ; elle revient à la prochaine alerte
    property bool batterieRangee: false
    // Reconnaît la notification « Batterie faible », pour la retirer une fois le chargeur branché
    readonly property string categorieBatterie: "x-shell-fedora.batterie"
    Connections {
        target: Energie
        function onCritiqueChanged() {
            root.batterieRangee = false;
        }
        function onFaibleChanged() {
            if (Energie.faible)
                Quickshell.execDetached(["notify-send", "-a", Langue.tr("Énergie"), "-i", "battery-low", "-c", root.categorieBatterie,
                    Langue.tr("Batterie faible"), Langue.tr("Il reste %1 %. Pense à brancher le chargeur.", Energie.pourcent)]);
            else
                root.liste.filter(n => n.hints.category === root.categorieBatterie).forEach(n => n.dismiss());
        }
    }

    function critique(n) {
        return n.urgency === NotificationUrgency.Critical;
    }

    function marquerVues() {
        vuesA = Date.now();
    }

    function retirerBulle(id) {
        bulles = bulles.filter(b => b !== id);
    }

    // Bulle finie : la notification reste dans les non lues, sauf si l'appli l'a voulue passagère (« transient »)
    function ranger(n) {
        retirerBulle(n.id);
        if (n.transient)
            n.expire();
    }

    function toutEffacer() {
        for (const n of liste.slice())
            if (!critique(n))
                n.dismiss();
    }

    function ilYA(id) {
        const t = recues[id];
        if (!t)
            return "";
        const min = Math.floor((Date.now() - t) / 60000);
        if (min < 1)
            return Langue.tr("maintenant");
        if (min < 60)
            return Langue.tr("il y a %1 min", min);
        const h = Math.floor(min / 60);
        if (h < 24)
            return Langue.tr("il y a %1 h", h);
        return Langue.date(new Date(t), Langue.tr("d MMM"));
    }

    NotificationServer {
        id: serveur
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => {
                root.retirerBulle(n.id);
                const r = Object.assign({}, root.recues);
                delete r[n.id];
                root.recues = r;
            });
            // Après un rechargement du shell, les notifications gardées sont renvoyées : pas de nouvelle bulle
            if (n.lastGeneration)
                return;
            const r = Object.assign({}, root.recues);
            r[n.id] = Date.now();
            root.recues = r;
            if (root.nePasDeranger && !root.critique(n)) {
                root.ranger(n);
                return;
            }
            root.bulles = [n.id].concat(root.bulles.filter(b => b !== n.id));
            // Quatre bulles normales au plus : les plus anciennes vont tout de suite dans la pastille.
            // Celle qui arrive est comptée à part : elle n'est pas encore dans la liste.
            for (const v of root.bulles.map(id => root.liste.find(x => x.id === id)).filter(x => x && x.id !== n.id && !root.critique(x)).slice(root.critique(n) ? 4 : 3))
                root.ranger(v);
        }
    }

    // Garde « il y a … » à jour
    property int minute: 0
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.minute++
    }
}
