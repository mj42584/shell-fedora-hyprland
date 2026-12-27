pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Lecteur multimédia (MPRIS, natif dans Quickshell) : Spotify, Firefox, VLC…
// Le lecteur suivi est celui qui joue ; sinon le dernier qui a joué ; sinon le premier.
// Touches média : `qs -c shell-fedora-hyprland ipc call media basculer|suivant|precedent|pause`.
Singleton {
    id: root

    // playerctld relaie les autres lecteurs : on l'écarte pour ne pas les montrer deux fois.
    readonly property var lecteurs: Mpris.players.values.filter(p => p && !p.dbusName.includes("playerctld") && p.canControl && (p.trackTitle !== "" || p.identity !== ""))
    property var dernier: null
    // Lecteur choisi à la main (page Lecture de la pastille) : suivi tant qu'il est là
    property var choisi: null
    readonly property var actif: (lecteurs.includes(choisi) ? choisi : null) ?? lecteurs.find(p => p.isPlaying) ?? (lecteurs.includes(dernier) ? dernier : null) ?? lecteurs[0] ?? null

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
    // 75 → « 1:15 » ; 3 h et plus : « 3:00:00 »
    function mmss(s) {
        s = Math.max(0, Math.floor(s));
        const ms = String(Math.floor(s / 60) % 60).padStart(s >= 3600 ? 2 : 1, "0") + ":" + String(s % 60).padStart(2, "0");
        return s >= 3600 ? Math.floor(s / 3600) + ":" + ms : ms;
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
