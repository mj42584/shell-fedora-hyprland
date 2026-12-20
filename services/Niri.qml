pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Niri n'a pas de module natif dans Quickshell : on lit `niri msg --json event-stream`
// et on envoie les actions en JSON sur $NIRI_SOCKET.
Singleton {
    id: root

    // Hors de niri (Hyprland), ni flux d'événements ni prise
    readonly property bool actif: (Quickshell.env("NIRI_SOCKET") ?? "") !== ""

    // [{ id, idx, name, output, is_active, is_focused, active_window_id }]
    property var espaces: []
    // Nom de la sortie qui a le focus (bulles, OSD, lanceur s'y affichent)
    readonly property string ecranActif: espaces.find(e => e.is_focused)?.output ?? ""

    // Dispositions clavier : noms xkb et index courant (abrégés dans Compositeur.qml)
    property var dispositions: []
    property int dispositionActive: 0
    readonly property string nomDisposition: dispositions[dispositionActive] ?? ""

    function espacesDe(sortie) {
        return espaces.filter(e => e.output === sortie).sort((a, b) => a.idx - b.idx);
    }

    function envoyer(requete) {
        attente.push(JSON.stringify(requete));
        if (prise.connected)
            vider();
        else
            prise.connected = true;
    }

    function allerA(id) {
        envoyer({ Action: { FocusWorkspace: { reference: { Id: id } } } });
    }

    function action(nom, args) {
        const a = {};
        a[nom] = args ?? {};
        envoyer({ Action: a });
    }

    property var attente: []
    function vider() {
        while (attente.length > 0)
            prise.write(attente.shift() + "\n");
        prise.flush();
    }

    Socket {
        id: prise
        path: Quickshell.env("NIRI_SOCKET") ?? ""
        onConnectedChanged: if (connected) root.vider()
        parser: SplitParser {
            onRead: ligne => {
                if (ligne.includes("\"Err\""))
                    console.warn("niri :", ligne);
            }
        }
    }

    function appliquer(ev) {
        if (ev.KeyboardLayoutsChanged) {
            root.dispositions = ev.KeyboardLayoutsChanged.keyboard_layouts.names;
            root.dispositionActive = ev.KeyboardLayoutsChanged.keyboard_layouts.current_idx;
        } else if (ev.KeyboardLayoutSwitched) {
            root.dispositionActive = ev.KeyboardLayoutSwitched.idx;
        } else if (ev.WorkspacesChanged) {
            root.espaces = ev.WorkspacesChanged.workspaces;
        } else if (ev.WorkspaceActiveWindowChanged) {
            // null : plus aucune fenêtre sur l'espace (le dock s'affiche)
            const c = ev.WorkspaceActiveWindowChanged;
            root.espaces = root.espaces.map(e => e.id === c.workspace_id ? Object.assign({}, e, { active_window_id: c.active_window_id }) : e);
        } else if (ev.WorkspaceActivated) {
            const id = ev.WorkspaceActivated.id;
            const focus = ev.WorkspaceActivated.focused;
            const sortie = root.espaces.find(e => e.id === id)?.output;
            root.espaces = root.espaces.map(e => Object.assign({}, e, {
                is_active: e.output === sortie ? e.id === id : e.is_active,
                is_focused: focus ? e.id === id : e.is_focused
            }));
        }
    }

    Process {
        id: flux
        running: root.actif
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: ligne => {
                try {
                    root.appliquer(JSON.parse(ligne));
                } catch (e) {
                    console.warn("niri : événement illisible", ligne);
                }
            }
        }
        // Niri redémarré ou pas encore prêt : on réessaie
        onExited: if (root.actif) relance.start()
    }

    Timer {
        id: relance
        interval: 2000
        onTriggered: flux.running = true
    }
}
