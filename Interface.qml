import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.barre
import qs.modules.notifs
import qs.modules.osd
import qs.modules.lanceur
import qs.modules.glyphes
import qs.modules.verrou
import qs.modules.dialogues
import qs.modules.capture
import qs.modules.coin
import qs.modules.dock
import qs.modules.alttab
import qs.modules.parametres

// Tout le shell sauf le fond d'écran, chargé en arrière-plan par shell.qml
Scope {
    // Une pastille par écran ; elle s'ouvre sur cet écran
    Variants {
        model: Quickshell.screens
        Haut {}
    }

    // Coin actif en haut à gauche (vue d'ensemble, sous Hyprland)
    Variants {
        model: Quickshell.screens
        Coin {}
    }

    // Dock en bas : il monte quand la souris touche le bord bas, ou reste affiché
    Variants {
        id: ecransDock
        model: !Config.dock ? [] : Config.dockEcrans === "principal" ? Quickshell.screens.slice(0, 1) : Quickshell.screens
        DockEcran {}
    }
    Variants {
        model: Config.dockMasque === "toujours" && !Etat.pleinEcran ? ecransDock.model : []
        PlaceDock {}
    }

    // Sur l'écran actif (focus du compositeur)
    Bulles {}
    Osd {}
    Lanceur {}
    Capture {}
    PanneauGlyphes {}
    Selecteur {}

    // Un singleton ne démarre qu'à son premier usage : sans ceci, ni vérification des mises à jour, ni « ipc call maj »
    Component.onCompleted: Maj.demarre

    Verrou {}
    Extinction {}
    MotDePasseWifi {}
    PartageWifi {}

    // Paramètres du shell (Etat.parametres : la page affichée)
    LazyLoader {
        active: Etat.parametres !== ""
        FenetreParametres {}
    }
}
