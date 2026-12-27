pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

// Dock (19 déc., comme celui de GNOME) : applis épinglées, puis applis ouvertes non épinglées.
// Fenêtres : protocole wlr-foreign-toplevel (ToplevelManager), fourni par Hyprland.
// Épingles et lancements dans ~/.local/state/shell-fedora-hyprland/dock.json (ids des fichiers .desktop).
Singleton {
    id: root

    readonly property string dossierEtat: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/shell-fedora-hyprland"

    readonly property var epingles: etat.epingles
    readonly property var usages: etat.usages

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dossierEtat])

    // Fichier .desktop d'une fenêtre, d'après son app-id (« firefox », « org.gnome.Nautilus »…)
    function entreeDe(appId) {
        if (!appId)
            return null;
        // La fenêtre des paramètres du shell
        if (appId === "org.quickshell")
            appId = "shell-fedora-hyprland-parametres";
        return DesktopEntries.byId(appId) ?? (typeof DesktopEntries.heuristicLookup === "function" ? DesktopEntries.heuristicLookup(appId) : null);
    }

    // [{ id, entree, fenetres, epingle, active }] : épinglées dans leur ordre, puis les autres dans l'ordre d'ouverture
    readonly property var applis: {
        // Quickshell lit les .desktop en arrière-plan au démarrage : byId() rend null jusque-là et ne prévient pas.
        // Lire la liste ici refait le calcul quand la lecture se termine (sinon les épinglées restaient cachées).
        DesktopEntries.applications.values;
        const parId = {};
        const ordre = [];
        for (const t of ToplevelManager.toplevels.values) {
            if (Compositeur.compagnon(t))
                continue;
            const e = entreeDe(t.appId);
            const id = e?.id ?? t.appId ?? "";
            if (!id)
                continue;
            if (!parId[id]) {
                parId[id] = { entree: e, fenetres: [] };
                ordre.push(id);
            }
            parId[id].fenetres.push(t);
        }
        const r = [];
        for (const id of epingles) {
            const e = parId[id]?.entree ?? DesktopEntries.byId(id);
            if (e)
                r.push({ id: id, entree: e, fenetres: parId[id]?.fenetres ?? [], epingle: true });
        }
        for (const id of ordre)
            if (!epingles.includes(id))
                r.push({ id: id, entree: parId[id].entree, fenetres: parId[id].fenetres, epingle: false });
        for (const a of r)
            a.active = a.fenetres.some(t => t.activated);
        return r;
    }

    function estEpingle(id) {
        return epingles.includes(id);
    }
    function basculerEpingle(id) {
        if (!id)
            return;
        etat.epingles = estEpingle(id) ? epingles.filter(x => x !== id) : epingles.concat([id]);
    }

    // Une place plus tôt dans le dock : devant la précédente affichée (une épinglée désinstallée ne l'est pas)
    function avancer(id) {
        const visibles = applis.filter(a => a.epingle).map(a => a.id);
        const avant = visibles[visibles.indexOf(id) - 1];
        if (!avant)
            return;
        const r = epingles.filter(x => x !== id);
        r.splice(r.indexOf(avant), 0, id);
        etat.epingles = r;
    }

    // Lance une appli (comme le lanceur : les applis en terminal passent par le terminal de config.json)
    function lancer(entree) {
        if (!entree)
            return;
        // Compte pour « Souvent utilisées » (lanceur) ; les anciennes habitudes s'effacent peu à peu
        const u = {};
        for (const id in etat.usages)
            if (etat.usages[id] > 0.1)
                u[id] = etat.usages[id] * 0.98;
        u[entree.id] = (u[entree.id] ?? 0) + 1;
        etat.usages = u;
        if (entree.runInTerminal)
            Quickshell.execDetached({ command: Config.terminal.concat(entree.command), workingDirectory: entree.workingDirectory || Quickshell.env("HOME") });
        else
            entree.execute();
    }

    // Clic : lance l'appli fermée, va à la fenêtre d'une appli ouverte ; sur l'appli active, passe à sa fenêtre suivante
    // (pas de réduction sous Hyprland)
    function activer(a) {
        const n = a.fenetres.length;
        if (n === 0) {
            lancer(a.entree);
            return;
        }
        const i = a.fenetres.findIndex(t => t.activated);
        Compositeur.activer(a.fenetres[i >= 0 ? (i + 1) % n : 0]);
    }

    function quitter(a) {
        for (const t of a.fenetres)
            t.close();
    }

    // « Infos de l'application » : sa page dans Logiciels, comme GNOME
    function infos(a) {
        Quickshell.execDetached(["gnome-software", "--details=" + a.id + ".desktop"]);
    }

    FileView {
        path: root.dossierEtat + "/dock.json"
        printErrors: false
        // Petit fichier : lu tout de suite, pour ne pas montrer les épingles par défaut puis les siennes
        blockLoading: true
        onAdapterUpdated: writeAdapter()
        onLoadFailed: erreur => {
            if (erreur === FileViewError.FileNotFound)
                writeAdapter();
        }
        JsonAdapter {
            id: etat
            // Celles qui ne sont pas installées ne s'affichent pas
            property var epingles: ["firefox", "org.gnome.Nautilus", "kitty"]
            // Lancements par appli, du lanceur et du dock
            property var usages: ({})
        }
    }
}
