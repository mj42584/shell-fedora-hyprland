pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Lecteur multimédia (MPRIS, natif dans Quickshell) : Spotify, Firefox, VLC…
// Le lecteur suivi est celui qui joue ; sinon le dernier qui a joué ; sinon le premier.
// Touches média : `qs -c shell-fedora-niri ipc call media basculer|suivant|precedent|pause`.
Singleton {
    id: root

    // playerctld relaie les autres lecteurs : on l'écarte pour ne pas les montrer deux fois.
    readonly property var lecteurs: Mpris.players.values.filter(p => p && !p.dbusName.includes("playerctld") && p.canControl && (p.trackTitle !== "" || p.identity !== ""))
    property var dernier: null
    readonly property var actif: lecteurs.find(p => p.isPlaying) ?? (lecteurs.includes(dernier) ? dernier : null) ?? lecteurs[0] ?? null

    // Retenu pour le garder affiché une fois en pause
    onActifChanged: if (actif?.isPlaying) dernier = actif

    function basculer() {
        if (actif?.canTogglePlaying) actif.togglePlaying();
    }
    function suivant() {
        if (actif?.canGoNext) actif.next();
    }
    // Comme la plupart des lecteurs : au-delà de 3 s, retour au début du morceau
    function precedent() {
        if (!actif) return;
        if (actif.canSeek && actif.positionSupported && actif.position > 3) actif.position = 0;
        else if (actif.canGoPrevious) actif.previous();
    }
    function pause() {
        if (actif?.canPause) actif.pause();
    }

    IpcHandler {
        target: "media"
        function basculer(): void {
            root.basculer();
        }
        function suivant(): void {
            root.suivant();
        }
        function precedent(): void {
            root.precedent();
        }
        // Touche Arrêt : pause, pour garder la carte et pouvoir reprendre
        function pause(): void {
            root.pause();
        }
    }
}
