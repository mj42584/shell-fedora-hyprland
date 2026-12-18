pragma Singleton

import QtQuick
import Quickshell

// Niri ou Hyprland, selon la session : le reste du shell ne parle qu'à ce singleton.
Singleton {
    id: root

    readonly property bool hyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""

    readonly property var espaces: hyprland ? Hypr.espaces : Niri.espaces
    // Nom de la sortie qui a le focus (bulles, OSD, lanceur s'y affichent)
    readonly property string ecranActif: hyprland ? Hypr.ecranActif : Niri.ecranActif

    // Disposition clavier abrégée (« FR ») pour l'écran de verrouillage
    readonly property string disposition: {
        const n = hyprland ? Hypr.nomDisposition : Niri.nomDisposition;
        const codes = { "French": "FR", "English": "EN", "German": "DE", "Spanish": "ES", "Italian": "IT" };
        const k = Object.keys(codes).find(c => n.startsWith(c));
        return k ? codes[k] : n.slice(0, 2).toUpperCase();
    }

    function espacesDe(sortie) {
        return hyprland ? Hypr.espacesDe(sortie) : Niri.espacesDe(sortie);
    }
    function allerA(id) {
        hyprland ? Hypr.allerA(id) : Niri.allerA(id);
    }
    function quitter() {
        hyprland ? Hypr.quitter() : Niri.action("Quit", { skip_confirmation: false });
    }
    function capture() {
        hyprland ? Hypr.capture() : Niri.action("Screenshot", { show_pointer: false });
    }
}
