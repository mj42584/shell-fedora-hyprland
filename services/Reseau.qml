pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs

// Réseau : NetworkManager par le module natif de Quickshell 0.3 (Wi-Fi et Ethernet), et mode avion (rfkill).
Singleton {
    id: root

    // ---- Ethernet ----
    // Seulement les cartes dont le câble est branché
    readonly property var filaires: Networking.devices.values.filter(d => d.type === DeviceType.Wired && d.nmManaged && d.hasLink)
    // Celle qui sert ; câble branché mais connexion coupée : la tuile reste au Wi-Fi
    readonly property var filaire: filaires.find(d => d.connected) ?? filaires.find(d => d.state === ConnectionState.Connecting) ?? null
    function etatFilaire(d) {
        if (!d.connected)
            return etat(d) || "Non connecté";
        const v = d.linkSpeed;
        return v <= 0 ? "Connecté" : "Connecté · " + (v >= 1000 ? String(v / 1000).replace(".", ",") + " Gb/s" : v + " Mb/s");
    }

    // ---- Wi-Fi ----
    // shortcut: une seule carte Wi-Fi, la première ; à revoir pour un PC qui en a deux
    readonly property var carteWifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiActive: Networking.wifiEnabled
    readonly property var visibles: wifiActive ? (carteWifi?.networks.values.filter(r => r.name !== "") ?? []) : []
    // Le réseau actif, puis les connus, puis par force du signal : par paliers, pour que les lignes ne bougent pas sans cesse
    readonly property var reseaux: visibles.slice().sort((a, b) => b.connected - a.connected || b.stateChanging - a.stateChanging || b.known - a.known
        || palier(b) - palier(a) || a.name.localeCompare(b.name))
    readonly property var connecte: visibles.find(r => r.connected) ?? null
    readonly property var enCours: visibles.find(r => r.state === ConnectionState.Connecting) ?? null
    readonly property string icone: filaire ? "filaire" : !wifiActive ? "network-wireless-offline" : !connecte ? "network-wireless-signal-none" : iconeSignal(connecte)

    function palier(r) {
        return Math.min(3, Math.floor(r.signalStrength * 4));
    }
    function iconeSignal(r) {
        return "network-wireless-signal-" + ["weak", "ok", "good", "excellent"][palier(r)];
    }
    function etat(r) {
        return r.state === ConnectionState.Connecting ? "Connexion…" : r.state === ConnectionState.Disconnecting ? "Déconnexion…" : r.connected ? "Connecté" : "";
    }
    function etatWifi(r) {
        return essai === r.name ? "Connexion…" : etat(r) || (echec.ssid === r.name ? echec.texte : "");
    }
    function protege(r) {
        return r.security !== WifiSecurityType.Open && r.security !== WifiSecurityType.Owe;
    }
    // Protégé par un simple mot de passe (le reste, comme le Wi-Fi d'entreprise, se règle dans les paramètres réseau)
    function parMotDePasse(r) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(r.security);
    }
    function trouver(ssid) {
        return visibles.find(r => r.name === ssid) ?? null;
    }

    function basculerWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Recherche des réseaux tant que la liste est affichée. Pendant un essai aussi : sans elle, Quickshell oublie les réseaux inconnus.
    Binding {
        target: root.carteWifi
        when: root.carteWifi !== null
        property: "scannerEnabled"
        value: Etat.page === "wifi" || root.ssidDemande !== "" || root.essai !== ""
    }

    // ---- Connexion ----
    // Réseau que l'on essaie de rejoindre, à la demande de l'utilisateur ("" : aucun)
    property string essai: ""
    readonly property Network cible: essai !== "" ? trouver(essai) : null
    // Son profil n'existait pas avant l'essai : on le retire si l'essai échoue
    property bool nouveau: false
    property bool commence: false
    // Réseau quitté pour cet essai, à reprendre si l'on annule
    property string precedent: ""
    // Dernier échec, affiché sur la ligne du réseau
    property var echec: ({ ssid: "", texte: "" })

    // Réseau protégé : le shell demande le mot de passe (modules/dialogues/MotDePasseWifi.qml), comme GNOME
    property string ssidDemande: ""
    property string erreurWifi: ""
    readonly property bool connexionEnCours: essai !== ""

    function connecter(r) {
        if (r.connected || r.stateChanging || essai !== "")
            return;
        echec = { ssid: "", texte: "" };
        nouveau = !r.known;
        if (r.known || !protege(r)) {
            essayer(r, "");
        } else if (parMotDePasse(r)) {
            // Demandé d'abord : un essai sans mot de passe couperait la connexion en cours pour rien
            demander(r.name, "");
        } else if (Config.commandeParametresWifi.length > 0) {
            Etat.fermer();
            Quickshell.execDetached(Config.commandeParametresWifi);
        }
    }
    function demander(ssid, erreur) {
        erreurWifi = erreur;
        ssidDemande = ssid;
    }
    function connecterAvecMotDePasse(motDePasse) {
        const r = trouver(ssidDemande);
        if (!r)
            erreurWifi = texteEchec(ConnectionFailReason.WifiNetworkLost);
        else if (r.security !== WifiSecurityType.Sae && motDePasse.length < 8)
            erreurWifi = "Le mot de passe a au moins 8 caractères.";
        else
            essayer(r, motDePasse);
    }
    function essayer(r, motDePasse) {
        erreurWifi = "";
        commence = false;
        precedent = connecte?.name ?? precedent;
        essai = r.name;
        demarrage.restart();
        if (motDePasse !== "")
            r.connectWithPsk(motDePasse);
        else
            r.connect();
    }
    function finir() {
        demarrage.stop();
        sansRaison.stop();
        essai = "";
    }
    function reussir() {
        finir();
        nouveau = false;
        precedent = "";
        ssidDemande = "";
    }
    function rater(raison) {
        const ssid = essai, r = cible;
        finir();
        if (ssidDemande === ssid) {
            erreurWifi = texteEchec(raison);
        } else if (raison === ConnectionFailReason.NoSecrets && r && parMotDePasse(r)) {
            demander(ssid, "Le mot de passe enregistré ne convient pas.");
        } else {
            echec = { ssid: ssid, texte: raison === ConnectionFailReason.NoSecrets ? "Connexion impossible" : texteEchec(raison) };
            if (nouveau)
                r?.forget();
        }
    }
    function texteEchec(raison) {
        switch (raison) {
        case ConnectionFailReason.NoSecrets:
            return "Mot de passe incorrect. Veuillez réessayer.";
        case ConnectionFailReason.WifiAuthTimeout:
            return "Le réseau ne répond pas.";
        case ConnectionFailReason.WifiNetworkLost:
            return "Réseau introuvable.";
        }
        return "Connexion impossible.";
    }
    // Annuler une connexion en cours : on revient au réseau d'avant
    function annuler(r) {
        const mien = essai === r.name;
        const avant = mien ? trouver(precedent) : null;
        if (mien)
            finir();
        if (avant)
            avant.connect();
        else
            r.disconnect();
        if (mien && nouveau)
            r.forget();
    }
    function annulerDemande() {
        const r = trouver(ssidDemande);
        ssidDemande = "";
        erreurWifi = "";
        if (r && essai === r.name)
            annuler(r);
        else if (r && nouveau)
            r.forget();
    }

    onCibleChanged: if (essai !== "" && !cible) rater(ConnectionFailReason.WifiNetworkLost)
    Connections {
        target: root.cible
        function onStateChanged() {
            const e = root.cible.state;
            if (e === ConnectionState.Connected) {
                root.reussir();
            } else if (e === ConnectionState.Connecting) {
                root.commence = true;
                demarrage.stop();
                sansRaison.stop();
            } else if (e === ConnectionState.Disconnected && root.commence) {
                sansRaison.restart();
            }
        }
        function onConnectionFailed(raison) {
            root.rater(raison);
        }
    }
    // Quickshell ne signale pas tous les échecs (pas d'adresse IP, par exemple) : retombé sans raison, c'est raté
    Timer {
        id: sansRaison
        interval: 500
        onTriggered: root.rater(ConnectionFailReason.Unknown)
    }
    // NetworkManager a refusé l'essai sans même le commencer
    Timer {
        id: demarrage
        interval: 10000
        onTriggered: root.rater(ConnectionFailReason.Unknown)
    }

    // ---- Mode avion ----
    property bool avion: false
    function basculerAvion() {
        rfkill.command = ["rfkill", avion ? "unblock" : "block", "all"];
        rfkill.running = true;
    }
    Process {
        id: rfkill
        onExited: lireAvion.restart()
    }
    // Une ligne par changement, d'où qu'il vienne (touche du clavier, autre appli)
    Process {
        running: true
        command: ["rfkill", "event"]
        stdout: SplitParser {
            onRead: lireAvion.restart()
        }
    }
    Timer {
        id: lireAvion
        interval: 100
        running: true
        onTriggered: lecture.running = true
    }
    Process {
        id: lecture
        command: ["rfkill", "-J", "-o", "SOFT"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const rf = Object.values(JSON.parse(text || "{}"))[0] ?? [];
                    root.avion = rf.length > 0 && rf.every(d => d.soft === "blocked");
                } catch (e) {
                    root.avion = false;
                }
            }
        }
    }
}
