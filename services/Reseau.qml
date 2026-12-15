pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Réseau (NetworkManager via nmcli) et mode avion (rfkill).
// Quickshell 0.2 n'a pas encore de module réseau : on lit nmcli et on suit `nmcli monitor`.
Singleton {
    id: root

    property bool wifiActive: false
    property bool filaire: false
    // [{ ssid, signal, securise, actif }] trié par signal
    property var reseaux: []
    readonly property var connecte: reseaux.find(r => r.actif) ?? null
    readonly property string icone: filaire && !connecte ? "network-wired" : !wifiActive ? "network-wireless-offline" : !connecte ? "network-wireless-signal-none" : iconeSignal(connecte.signal)
    function iconeSignal(signal) {
        return "network-wireless-signal-" + (signal >= 75 ? "excellent" : signal >= 50 ? "good" : signal >= 25 ? "ok" : "weak");
    }

    property bool avion: false

    function basculerWifi() {
        lancer(["nmcli", "radio", "wifi", wifiActive ? "off" : "on"]);
    }
    function connecter(ssid) {
        lancer(["nmcli", "device", "wifi", "connect", ssid]);
    }
    function rechercher() {
        lancer(["nmcli", "device", "wifi", "rescan"]);
    }
    function basculerAvion() {
        lancer(["rfkill", avion ? "unblock" : "block", "all"]);
    }

    function lancer(cmd) {
        const p = action.createObject(root, { command: cmd });
        p.running = true;
    }
    Component {
        id: action
        Process {
            stderr: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "")
                        return;
                    console.warn(text.trim());
                    // Réseau protégé inconnu : le mot de passe se saisit dans les paramètres Wi-Fi
                    if (/secrets|password|mot de passe/i.test(text))
                        Quickshell.execDetached(Config.commandeParametresWifi);
                }
            }
            onExited: {
                actualiser.restart();
                destroy();
            }
        }
    }

    // nmcli -t échappe les « : » des noms en « \: »
    function champs(ligne) {
        return ligne.replace(/\\:/g, "\u0001").split(":").map(c => c.replace(/\u0001/g, ":"));
    }

    Process {
        id: lecture
        command: ["sh", "-c", "nmcli -t -f WIFI general; echo --; nmcli -t -f TYPE,STATE device; echo --; nmcli -t -f ACTIVE,SSID,SIGNAL,SECURITY device wifi list --rescan no; echo --; rfkill -J -o SOFT 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("--\n");
                root.wifiActive = (parts[0] ?? "").trim() === "enabled";
                root.filaire = (parts[1] ?? "").split("\n").some(l => l.startsWith("ethernet:connected"));
                const vus = {};
                for (const l of (parts[2] ?? "").split("\n")) {
                    if (!l)
                        continue;
                    const [actif, ssid, signal, secu] = root.champs(l);
                    if (!ssid || (vus[ssid] && !actif.startsWith("yes")))
                        continue;
                    vus[ssid] = { ssid: ssid, signal: parseInt(signal) || 0, securise: !!secu, actif: actif === "yes" };
                }
                root.reseaux = Object.values(vus).sort((a, b) => b.actif - a.actif || b.signal - a.signal);
                try {
                    const rf = Object.values(JSON.parse(parts[3] || "{}"))[0] ?? [];
                    root.avion = rf.length > 0 && rf.every(d => d.soft === "blocked");
                } catch (e) {
                    root.avion = false;
                }
            }
        }
    }

    Timer {
        id: actualiser
        interval: 300
        running: true
        onTriggered: lecture.running = true
    }

    // Toute modification signalée par NetworkManager relance une lecture
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: actualiser.restart()
        }
    }

    // Le signal Wi-Fi bouge sans événement : relecture lente
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: actualiser.restart()
    }
}
