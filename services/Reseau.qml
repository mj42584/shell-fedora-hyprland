pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs

// Réseau : NetworkManager par le module natif de Quickshell 0.3 (Wi-Fi et Ethernet), réseau masqué (outils/wifi-masque.sh) et mode avion (rfkill).
Singleton {
    id: root

    // ---- Ethernet ----
    // Seulement les cartes dont le câble est branché
    readonly property var filaires: Networking.devices.values.filter(d => d.type === DeviceType.Wired && d.nmManaged && d.hasLink)
    // Celle qui sert ; câble branché mais connexion coupée : la tuile reste au Wi-Fi
    readonly property var filaire: filaires.find(d => d.connected) ?? filaires.find(d => d.state === ConnectionState.Connecting) ?? null
    function nomFilaire(d) {
        return filaires.length > 1 ? "Ethernet (" + d.name + ")" : "Ethernet";
    }
    function etatFilaire(d) {
        if (!d.connected)
            return etat(d) || Langue.tr("Non connecté");
        const v = d.linkSpeed;
        return manque !== "" ? Langue.tr("Connecté · %1", manque) : v <= 0 ? Langue.tr("Connecté") : Langue.tr("Connecté · %1", v >= 1000 ? Langue.tr("%1 Gb/s", Langue.nombre(v / 1000)) : Langue.tr("%1 Mb/s", v));
    }

    // ---- Wi-Fi ----
    // shortcut: une seule carte Wi-Fi, la première ; à revoir pour un PC qui en a deux
    readonly property var carteWifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiActive: Networking.wifiEnabled
    readonly property var tous: carteWifi?.networks.values.filter(r => r.name !== "") ?? []
    // Quickshell garde aussi les réseaux enregistrés hors de portée, avec un signal nul
    readonly property var visibles: wifiActive ? tous.filter(r => r.signalStrength > 0 || r.connected || r.stateChanging) : []
    readonly property var enregistres: tous.filter(r => r.known).sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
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
        return r.state === ConnectionState.Connecting ? Langue.tr("Connexion…") : r.state === ConnectionState.Disconnecting ? Langue.tr("Déconnexion…") : r.connected ? Langue.tr("Connecté") : "";
    }
    function etatWifi(r) {
        return essai === r.name ? Langue.tr("Connexion…") : r.connected && !filaire && manque !== "" ? Langue.tr("Connecté · %1", manque) : etat(r) || (echec.ssid === r.name ? echec.texte : "");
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
        value: Etat.page === "wifi" || Etat.parametres === "reseau" || root.ssidDemande !== "" || root.demandeMasque || root.essai !== ""
    }

    // Connexion automatique : portée par le profil enregistré, vraie par défaut
    property int profilsLus: 0
    function auto(r) {
        profilsLus;
        return r.nmSettings.some(p => p.read()?.connection?.autoconnect ?? true);
    }
    function basculerAuto(r) {
        const oui = !auto(r);
        for (const p of r.nmSettings)
            p.write({ connection: { autoconnect: oui } });
    }
    Instantiator {
        model: root.enregistres.reduce((l, r) => l.concat(r.nmSettings), [])
        Connections {
            required property var modelData
            target: modelData
            function onLoaded() {
                root.profilsLus++;
            }
            function onSettingsChanged() {
                root.profilsLus++;
            }
        }
    }

    // ---- Accès à Internet (vérifié par NetworkManager) ----
    // Page à remplir avant d'avoir Internet (hôtel, gare)
    readonly property bool portail: Networking.connectivity === NetworkConnectivity.Portal
    readonly property string manque: portail ? Langue.tr("page à ouvrir") : Networking.connectivity === NetworkConnectivity.Limited ? Langue.tr("sans Internet") : ""
    onPortailChanged: if (portail) avisPortail.running = true
    function ouvrirPortail() {
        Etat.fermer();
        // La page d'essai de GNOME, en http : c'est elle que le réseau détourne vers la sienne
        Compositeur.ouvrirWeb("http://nmcheck.gnome.org/");
    }
    Process {
        id: avisPortail
        command: ["notify-send", "-a", Langue.tr("Réseau"), "-i", "network-wireless", "-A", "default=" + Langue.tr("Ouvrir"), "-A", "ouvrir=" + Langue.tr("Ouvrir la page"),
            Langue.tr("Connexion à terminer"), Langue.tr("Ce réseau demande de passer par sa page avant de donner accès à Internet.")]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "" && root.portail) root.ouvrirPortail()
        }
    }
    // NetworkManager ne revérifie que toutes les quelques minutes : la page remplie, il faut le voir tout de suite
    Timer {
        interval: 10000
        running: root.portail
        repeat: true
        onTriggered: Networking.checkConnectivity()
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
    readonly property bool connexionEnCours: essai !== "" || masque.running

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
            erreurWifi = Langue.tr("Le mot de passe a au moins 8 caractères.");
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
            demander(ssid, Langue.tr("Le mot de passe enregistré ne convient pas."));
        } else {
            echec = { ssid: ssid, texte: raison === ConnectionFailReason.NoSecrets ? Langue.tr("Connexion impossible") : texteEchec(raison) };
            if (nouveau)
                r?.forget();
        }
    }
    function texteEchec(raison) {
        switch (raison) {
        case ConnectionFailReason.NoSecrets:
            return Langue.tr("Mot de passe incorrect. Veuillez réessayer.");
        case ConnectionFailReason.WifiAuthTimeout:
            return Langue.tr("Le réseau ne répond pas.");
        case ConnectionFailReason.WifiNetworkLost:
            return Langue.tr("Réseau introuvable.");
        }
        return Langue.tr("Connexion impossible.");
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
            // Par la carte : Quickshell refuse de déconnecter un réseau pas encore connecté
            r.device.disconnect();
        if (mien && nouveau)
            r.forget();
    }
    // Réseau masqué : le même dialogue, avec le nom à taper
    property bool demandeMasque: false
    function demanderMasque() {
        erreurWifi = "";
        demandeMasque = true;
    }
    function connecterMasque(ssid, motDePasse) {
        const r = trouver(ssid) ?? enregistres.find(e => e.name === ssid);
        erreurWifi = "";
        if (r) {
            // Il est dans la liste, ou déjà enregistré : comme un clic dessus
            demandeMasque = false;
            connecter(r);
            if (ssidDemande === ssid && motDePasse !== "")
                connecterAvecMotDePasse(motDePasse);
        } else if (motDePasse !== "" && motDePasse.length < 8) {
            erreurWifi = Langue.tr("Le mot de passe a au moins 8 caractères.");
        } else {
            masque.ssid = ssid;
            masque.motDePasse = motDePasse;
            masque.running = true;
        }
    }
    Process {
        id: masque
        property string ssid
        property string motDePasse
        command: ["sh", Quickshell.shellPath("outils/wifi-masque.sh"), ssid]
        stdinEnabled: true
        onStarted: {
            write(motDePasse + "\n");
            motDePasse = "";
        }
        stderr: StdioCollector {
            id: sortieMasque
        }
        onExited: code => {
            if (code === 0)
                root.demandeMasque = false;
            else if (root.demandeMasque)
                root.erreurWifi = root.texteEchec(/secrets/i.test(sortieMasque.text) ? ConnectionFailReason.NoSecrets
                    : /could not be found|timeout/i.test(sortieMasque.text) ? ConnectionFailReason.WifiNetworkLost : ConnectionFailReason.Unknown);
        }
    }

    // Partager un réseau enregistré : son mot de passe et son QR code (modules/dialogues/PartageWifi.qml)
    property bool partageOuvert: false
    property string partageNom: ""
    property string partageTexte: ""
    property string partageMotDePasse: ""
    property string partageQr: ""
    property bool partageCopie: false
    // Un réseau ouvert ou à simple mot de passe ; la sécurité vient du profil : un réseau hors de portée n'en annonce pas
    function partageable(r) {
        profilsLus;
        return [undefined, "wpa-psk", "sae"].includes(r.nmSettings[0]?.read()?.["802-11-wireless-security"]?.["key-mgmt"]);
    }
    function partager(r) {
        oublierPartage();
        partageNom = r.name;
        partage.command = ["sh", Quickshell.shellPath("outils/wifi-partage.sh"), r.nmSettings[0].read().connection.uuid];
        partage.protege = r.nmSettings[0].read()["802-11-wireless-security"] !== undefined;
        partage.running = true;
    }
    function oublierPartage() {
        partageMotDePasse = "";
        partageQr = "";
        partageCopie = false;
    }
    function copierMotDePasse() {
        copie.running = true;
    }
    Process {
        id: partage
        property bool protege
        stdout: StdioCollector {
            id: sortiePartage
        }
        onExited: code => {
            const [motDePasse, qr] = sortiePartage.text.split("\n");
            root.partageMotDePasse = motDePasse;
            root.partageQr = qr ?? "";
            root.partageTexte = code !== 0 ? Langue.tr("Impossible de lire ce réseau.") : partage.protege && motDePasse === "" ? Langue.tr("Le mot de passe de ce réseau n’est pas enregistré.")
                : root.partageQr !== "" ? Langue.tr("Scannez le code avec un téléphone pour rejoindre ce réseau.") : Langue.tr("Installez le paquet qrencode pour afficher aussi un QR code.");
            root.partageOuvert = true;
        }
    }
    // Par stdin, pour ne pas le montrer dans ps ; « sensitive » : cliphist ne le garde pas dans l'historique (wl-clipboard 2.3)
    Process {
        id: copie
        command: ["sh", "-c", "wl-copy --sensitive 2>/dev/null || wl-copy"]
        stdinEnabled: true
        onStarted: {
            write(root.partageMotDePasse);
            stdinEnabled = false;
        }
        onExited: code => {
            stdinEnabled = true;
            root.partageCopie = code === 0;
        }
    }

    function annulerDemande() {
        demandeMasque = false;
        // Le script retire lui-même son profil
        masque.running = false;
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
