pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Son (Pipewire) et témoins de confidentialité (micro, caméra, partage d'écran).
Singleton {
    id: root

    readonly property PwNode sortie: Pipewire.defaultAudioSink
    readonly property PwNode entree: Pipewire.defaultAudioSource

    readonly property real volume: sortie?.audio?.volume ?? 0
    readonly property bool muet: sortie?.audio?.muted ?? false
    readonly property real volumeMicro: entree?.audio?.volume ?? 0
    readonly property bool microMuet: entree?.audio?.muted ?? false

    readonly property string icone: muet || volume <= 0 ? "audio-volume-muted" : volume < 0.34 ? "audio-volume-low" : volume < 0.67 ? "audio-volume-medium" : "audio-volume-high"

    function regler(v) {
        if (!sortie?.audio)
            return;
        sortie.audio.muted = false;
        sortie.audio.volume = Math.max(0, Math.min(1, v));
    }
    function reglerMicro(v) {
        if (entree?.audio)
            entree.audio.volume = Math.max(0, Math.min(1, v));
    }
    function basculerMuet() {
        if (sortie?.audio)
            sortie.audio.muted = !sortie.audio.muted;
    }
    function basculerMicroMuet() {
        if (entree?.audio)
            entree.audio.muted = !entree.audio.muted;
    }

    // Sorties son (cartes, casques), pour le menu « Sortie son »
    readonly property var sorties: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    function choisirSortie(n) {
        Pipewire.preferredDefaultAudioSink = n;
    }
    function nomNoeud(n) {
        return n?.description || n?.nickname || n?.name || "";
    }

    // Témoins : un lien Pipewire actif depuis le micro, une caméra ou une capture d'écran.
    // shortcut: le partage d'écran est reconnu au nom du nœud créé par niri ou xdg-desktop-portal-hyprland ; à revoir si les témoins se trompent.
    readonly property var _liens: Pipewire.linkGroups.values
    readonly property bool microUtilise: _liens.some(l => l.target?.type === PwNodeType.AudioInStream && l.source && !l.source.isSink)
    readonly property bool ecranPartage: _liens.some(l => l.source?.type === PwNodeType.VideoSource && root._estCapture(l.source))
    readonly property bool cameraUtilisee: _liens.some(l => l.source?.type === PwNodeType.VideoSource && !root._estCapture(l.source))
    function _estCapture(n) {
        const nom = ((n.name ?? "") + " " + (n.description ?? "")).toLowerCase();
        return nom.includes("niri") || nom.includes("xdph") || nom.includes("screen") || nom.includes("xdpw");
    }
    // Un seul témoin à la fois, par ordre d'importance (comme GNOME)
    readonly property string temoin: ecranPartage || Etat.enregistrementEcran ? "ecran" : cameraUtilisee ? "camera" : microUtilise ? "micro" : ""

    PwObjectTracker {
        objects: [root.sortie, root.entree]
    }

    // OSD : signaler les changements de volume (pas l'état initial ni un changement de sortie)
    signal volumeChange
    property bool _pret: false
    onVolumeChanged: if (_pret) volumeChange()
    onMuetChanged: if (_pret) volumeChange()
    onSortieChanged: {
        _pret = false;
        armement.restart();
    }
    Timer {
        id: armement
        interval: 500
        running: true
        onTriggered: root._pret = true
    }
}
