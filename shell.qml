//@ pragma IconTheme Papirus-Dark
//@ pragma ShellId shell-fedora-niri

import QtQuick
import Quickshell
import qs.services
import qs.modules.barre
import qs.modules.notifs
import qs.modules.osd
import qs.modules.lanceur
import qs.modules.glyphes
import qs.modules.verrou
import qs.modules.dialogues
import qs.modules.fond
import qs.modules.capture
import qs.modules.coin
import qs.modules.dock

// Shell Quickshell pour Niri ou Hyprland (voir CLAUDE.md). Lancement : qs -c shell-fedora-niri
ShellRoot {
    // Fond d'écran, sous tout le reste (remplace swaybg)
    Variants {
        model: Quickshell.screens
        Fond {}
    }

    // Une barre (ou une pastille) par écran ; ses panneaux s'ouvrent sur cet écran
    Variants {
        model: Quickshell.screens
        Haut {}
    }

    // Coin actif en haut à gauche (vue d'ensemble, sous Hyprland)
    Variants {
        model: Quickshell.screens
        Coin {}
    }

    // Dock en bas, masqué : il monte quand la souris touche le bord bas
    Variants {
        model: Quickshell.screens
        DockEcran {}
    }

    // Sur l'écran actif (focus du compositeur)
    Bulles {}
    Osd {}
    Lanceur {}
    Capture {}
    PanneauGlyphes {}

    Verrou {}
    Extinction {}
    // Agent polkit maison sous niri ; sous Hyprland c'est hyprpolkitagent (lancé par hyprland.lua)
    LazyLoader {
        active: !Compositeur.hyprland
        Polkit {}
    }
    MotDePasseWifi {}
}
