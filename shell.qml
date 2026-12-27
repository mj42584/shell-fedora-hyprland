//@ pragma IconTheme Papirus-Dark
//@ pragma ShellId shell-fedora-hyprland

import QtQuick
import Quickshell
import qs.modules.fond

// Shell Quickshell pour Hyprland (voir CLAUDE.md). Lancement : qs -c shell-fedora-hyprland
// Au démarrage de la session, le fond d'écran s'affiche d'abord ; le reste (Interface.qml) se charge
// ensuite en arrière-plan, pour raccourcir le noir entre l'écran de connexion et le bureau.
ShellRoot {
    // Fond d'écran, sous tout le reste (remplace swaybg)
    Variants {
        model: Quickshell.screens
        Fond {}
    }

    LazyLoader {
        source: Quickshell.shellPath("Interface.qml")
        activeAsync: true
    }
}
