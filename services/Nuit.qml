pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Éclairage nocturne : le compositeur gère le protocole gamma, un petit outil le pilote (gammastep par défaut).
// shortcut: allumé = chaud en permanence, sans horaire ; ajouter un horaire (comme GNOME) si besoin.
Singleton {
    readonly property bool actif: Config.eclairageNocturne

    function basculer() {
        Config.eclairageNocturne = !Config.eclairageNocturne;
    }

    Process {
        running: Config.eclairageNocturne
        command: Config.commandeEclairageNocturne
    }
}
