pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth (BlueZ, module natif de Quickshell)
Singleton {
    id: root

    readonly property BluetoothAdapter adaptateur: Bluetooth.defaultAdapter
    readonly property bool disponible: adaptateur !== null
    readonly property bool actif: adaptateur?.enabled ?? false
    // Appareils appairés, connectés d'abord
    readonly property var appareils: (adaptateur?.devices.values ?? []).filter(d => d.paired || d.connected).sort((a, b) => b.connected - a.connected)
    readonly property var connecte: appareils.find(d => d.connected) ?? null

    function basculer() {
        if (adaptateur)
            adaptateur.enabled = !adaptateur.enabled;
    }
    function basculerAppareil(d) {
        if (!actif)
            adaptateur.enabled = true;
        d.connected = !d.connected;
    }
}
