import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Outil de capture d'écran (fonctions de GNOME et de Windows 11, disposition de Windows 11) : Impr. écran.
// Barre d'outils sur une ligne en bas au centre : Image | Vidéo · Zone, Écran, Fenêtre · Texte, pipette, pointeur (ou micro, son du PC) · Capturer · fermer.
// Zone (modifiable : poignées, déplacement, nouvelle sélection) / Écran / Fenêtre ; Image, Vidéo ou Texte ; pointeur, pipette, son.
// Image : grim (zone, écran, fenêtre active) → presse-papiers + ~/Pictures/Screenshots + notification, puis un éclair.
// Texte : grim + tesseract → presse-papiers. Pipette : clic sur un pixel → « #rrggbb » dans le presse-papiers.
// Vidéo : compte à rebours 3, 2, 1 puis outils/enregistrer.sh (wf-recorder, micro et / ou son du PC) → ~/Videos/Screencasts ;
// arrêt par la pilule d'enregistrement ou Impr. écran.
Scope {
    id: root

    readonly property bool ouvert: Etat.captureOuverte
    readonly property var modes: [
        { icone: "edit-select-all", titre: Langue.tr("Zone") },
        { icone: "video-display", titre: Langue.tr("Écran") },
        { icone: "focus-windows", titre: Langue.tr("Fenêtre") }
    ]
    readonly property var types: [
        { id: "image", icone: "camera-photo", titre: Langue.tr("Image") },
        { id: "video", icone: "camera-video", titre: Langue.tr("Vidéo") }
    ]
    property int mode: 0
    property string type: "image"
    property bool pointeur: false
    property bool micro: false
    property bool sonSysteme: true
    // Fenêtre : image seulement (pas de vidéo d'une fenêtre, comme GNOME ; pas d'OCR d'une fenêtre)
    readonly property bool fenetreInterdite: type === "video"
    // Copier le texte (bouton Texte, comme l'extracteur de texte de Windows 11) plutôt qu'une image
    property bool ocr: false

    // Pipette en cours, compte à rebours avant la vidéo (3, 2, 1 ; 0 = rien)
    property bool pipette: false
    property int decompte: 0

    // Écran figé à l'ouverture ; zone en coordonnées de cet écran, gardée d'une fois sur l'autre (comme GNOME)
    property var ecran: Etat.ecranActif
    property rect zone: Qt.rect(0, 0, 0, 0)

    onOuvertChanged: {
        if (!ouvert)
            return;
        pipette = false;
        ecran = Etat.ecranActif;
        if (zone.width < 8 || zone.right > ecran.width || zone.bottom > ecran.height)
            zone = Qt.rect(ecran.width / 4, ecran.height / 4, ecran.width / 2, ecran.height / 2);
        clavier.forceActiveFocus();
    }

    IpcHandler {
        target: "capture"
        // Impr. écran : ouvre l'outil, ou arrête l'enregistrement en cours
        function ouvrir(): void {
            if (enregistreur.running) {
                enregistreur.running = false;
                return;
            }
            Etat.fermer();
            Etat.lanceurOuvert = false;
            Etat.captureOuverte = true;
        }
    }

    function fermer() {
        Etat.captureOuverte = false;
        pipette = false;
        decompte = 0;
    }

    function choisirType(t) {
        type = t;
        if (fenetreInterdite && mode === 2)
            mode = 0;
    }

    function capturer(texte) {
        if (((fenetreInterdite || texte) && mode === 2) || (mode === 0 && (zone.width < 8 || zone.height < 8)))
            return;
        ocr = !!texte;
        if (type === "video") {
            Etat.captureOuverte = false;
            decompte = 3;
            return;
        }
        Etat.captureOuverte = false;
        declencher.restart();
    }

    function prendrePipette() {
        Etat.captureOuverte = false;
        pipette = true;
    }

    // Cible pour grim et wf-recorder : -g "x,y lxh" en coordonnées globales, ou -o sortie
    function cible() {
        if (mode === 1)
            return ["-o", ecran.name];
        const z = zone;
        return ["-g", Math.round(ecran.x + z.x) + "," + Math.round(ecran.y + z.y) + " " + Math.round(z.width) + "x" + Math.round(z.height)];
    }

    // Textes des notifications et noms des fichiers, pour capture.sh, enregistrer.sh et la copie de texte
    readonly property var textes: ({
        T_APPLI: Langue.tr("Capture d’écran"),
        T_OUVRIR: Langue.tr("Ouvrir"),
        T_COPIE: Langue.tr("Texte copié"),
        T_COLLER: Langue.tr("Collez-le où vous voulez"),
        T_AUCUN: Langue.tr("Aucun texte trouvé"),
        T_ESSAYER: Langue.tr("Essayez une zone plus grande"),
        T_IMAGE: Langue.tr("Capture d’écran effectuée"),
        T_IMAGE_DOSSIER: Langue.tr("Copiée dans le presse-papiers et enregistrée dans"),
        T_IMAGE_NOM: Langue.tr("Capture d’écran du"),
        T_VIDEO: Langue.tr("Enregistrement d’écran effectué"),
        T_VIDEO_DOSSIER: Langue.tr("Enregistré dans"),
        T_VIDEO_NOM: Langue.tr("Enregistrement d’écran du")
    })

    // L'outil et le voile doivent avoir disparu avant la capture
    Timer {
        id: declencher
        interval: Theme.dureeFermer + 100
        onTriggered: {
            if (root.ocr) {
                capture.command = ["sh", "-c",
                    't=$(grim "$@" - | tesseract stdin stdout -l fra+eng 2>/dev/null); '
                    + 'if [ -n "$(printf %s "$t" | tr -d "[:space:]")" ]; then printf %s "$t" | wl-copy '
                    + '&& notify-send -a "$T_APPLI" -i edit-copy "$T_COPIE" "$T_COLLER"; '
                    + 'else notify-send -a "$T_APPLI" -i dialog-information "$T_AUCUN" "$T_ESSAYER"; false; fi',
                    "sh"].concat(root.cible());
                capture.running = true;
            } else if (root.type === "video") {
                const son = root.micro && root.sonSysteme ? "les-deux" : root.micro ? "micro" : root.sonSysteme ? "systeme" : "aucun";
                enregistreur.command = ["sh", Quickshell.shellPath("outils/enregistrer.sh"), son].concat(root.cible());
                enregistreur.running = true;
            } else if (root.mode === 2) {
                // Fenêtre active : le script lit sa position avec hyprctl et passe par grim.
                capture.command = ["sh", Quickshell.shellPath("outils/capture.sh"), "fenetre"];
                capture.running = true;
            } else {
                capture.command = ["sh", Quickshell.shellPath("outils/capture.sh"), "zone"].concat(root.pointeur ? ["-c"] : []).concat(root.cible());
                capture.running = true;
            }
        }
    }

    function echec(titre, dit, code) {
        console.warn("capture : " + titre + " (code " + code + ")");
        Quickshell.execDetached(["notify-send", "-a", Langue.tr("Capture d’écran"), "-i", "dialog-error", titre, dit]);
    }

    // Capture d'image ou de texte ; un éclair blanc sur la zone quand elle a réussi (comme GNOME)
    Process {
        id: capture
        environment: root.textes
        onExited: code => {
            if (code === 0)
                eclair.lancer();
            else if (!root.ocr) // la copie de texte prévient elle-même
                root.echec(Langue.tr("La capture a échoué"), Langue.tr("Aucune image n’a été enregistrée."), code);
        }
    }

    // Compte à rebours de la vidéo : 3, 2, 1, puis l'enregistrement
    Timer {
        running: root.decompte > 0
        interval: 1000
        repeat: true
        onTriggered: {
            root.decompte--;
            if (root.decompte === 0)
                declencher.restart();
        }
    }

    // ---- Enregistrement vidéo ----
    Process {
        id: enregistreur
        environment: root.textes
        property int secondes: 0
        onRunningChanged: {
            if (running)
                secondes = 0;
            Etat.enregistrementEcran = running;
        }
        // running = false envoie SIGTERM : le script arrête wf-recorder, qui termine le fichier
        // La notification (clic = ouvrir) vient du script
        onExited: code => {
            if (code !== 0)
                root.echec(Langue.tr("L’enregistrement a échoué"), Langue.tr("La vidéo est absente ou incomplète."), code);
        }
    }
    Timer {
        running: enregistreur.running
        interval: 1000
        repeat: true
        onTriggered: enregistreur.secondes++
    }

    // Pilule d'enregistrement : point accent qui pulse, durée, arrêt (en bas au centre, à la place de la barre d'outils)
    PanelWindow {
        screen: root.ecran
        visible: enregistreur.running || pilule.opacity > 0
        anchors.bottom: true
        margins.bottom: 64 - Theme.decalageMax
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: pilule.width
        implicitHeight: pilule.height + Theme.decalageMax
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "shell-fedora-hyprland-enregistrement"

        Rectangle {
            id: pilule
            y: enregistreur.running ? 0 : Theme.decalageMax
            width: ligne.width + 2 * Theme.espace.s
            height: 48
            radius: height / 2
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            opacity: enregistreur.running ? 1 : 0
            Fondu on opacity {}
            Fondu on y {
                ouverture: targetValue === 0
            }

            Row {
                id: ligne
                anchors.centerIn: parent
                spacing: Theme.espace.s
                leftPadding: Theme.espace.s
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10
                    height: 10
                    radius: 5
                    color: Theme.accent
                    Pulsation on opacity {
                        running: enregistreur.running
                    }
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    text: Math.floor(enregistreur.secondes / 60) + ":" + String(enregistreur.secondes % 60).padStart(2, "0")
                    font.weight: Theme.poidsFort
                    font.features: { "tnum": 1 }
                }
                BoutonRond {
                    anchors.verticalCenter: parent.verticalCenter
                    icone: "media-playback-stop"
                    fond: Theme.accent
                    Accessible.name: Langue.tr("Arrêter l’enregistrement")
                    onClicked: enregistreur.running = false
                }
            }
        }
    }

    // ---- L'outil ----
    PanelWindow {
        id: fenetre

        readonly property bool actif: root.ouvert || root.pipette || root.decompte > 0

        screen: root.ecran
        visible: actif || panneau.opacity > 0 || calque.opacity > 0 || eclair.opacity > 0
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "shell-fedora-hyprland-capture"
        WlrLayershell.keyboardFocus: actif ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onActifChanged: if (actif) clavier.forceActiveFocus()

        // Clavier : ← / → mode, V image ou vidéo, T texte, C pipette, P pointeur, Entrée ou Espace capture, Échap ferme
        Item {
            id: clavier
            focus: true
            Keys.onEscapePressed: root.fermer()
            Keys.onLeftPressed: if (root.ouvert) root.mode = (root.mode + (root.fenetreInterdite ? 1 : 2)) % (root.fenetreInterdite ? 2 : 3)
            Keys.onRightPressed: if (root.ouvert) root.mode = (root.mode + 1) % (root.fenetreInterdite ? 2 : 3)
            Keys.onReturnPressed: if (root.ouvert) root.capturer()
            Keys.onEnterPressed: if (root.ouvert) root.capturer()
            Keys.onSpacePressed: if (root.ouvert) root.capturer()
            Keys.onPressed: ev => {
                if (!root.ouvert)
                    return;
                if (ev.key === Qt.Key_P)
                    root.pointeur = !root.pointeur;
                else if (ev.key === Qt.Key_V)
                    root.choisirType(root.type === "video" ? "image" : "video");
                else if (ev.key === Qt.Key_T && root.type === "image")
                    root.capturer(true);
                else if (ev.key === Qt.Key_C && root.type === "image")
                    root.prendrePipette();
                else
                    return;
                ev.accepted = true;
            }
        }

        // Zone : assombri autour, cadre et poignées ; écran entier : un cadre. Reste pendant le compte à rebours.
        Item {
            id: calque
            anchors.fill: parent
            readonly property bool montre: root.ouvert || root.decompte > 0
            opacity: montre ? 1 : 0
            Fondu on opacity {}

            readonly property color voile: Qt.rgba(0, 0, 0, 0.5)
            readonly property bool zone: root.mode === 0

            Rectangle {
                visible: calque.zone
                width: parent.width
                height: root.zone.y
                color: calque.voile
            }
            Rectangle {
                visible: calque.zone
                y: root.zone.bottom
                width: parent.width
                height: parent.height - y
                color: calque.voile
            }
            Rectangle {
                visible: calque.zone
                y: root.zone.y
                width: root.zone.x
                height: root.zone.height
                color: calque.voile
            }
            Rectangle {
                visible: calque.zone
                x: root.zone.right
                y: root.zone.y
                width: parent.width - x
                height: root.zone.height
                color: calque.voile
            }
            Rectangle {
                visible: calque.zone
                x: root.zone.x - 1
                y: root.zone.y - 1
                width: root.zone.width + 2
                height: root.zone.height + 2
                color: "transparent"
                border.width: 2
                border.color: "white"
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        x: (index % 2 ? parent.width : 0) - width / 2
                        y: (index > 1 ? parent.height : 0) - height / 2
                        width: 16
                        height: 16
                        radius: 8
                        color: "white"
                        visible: root.decompte === 0
                    }
                }
            }
            Rectangle {
                visible: root.mode === 1
                anchors.fill: parent
                color: "transparent"
                border.width: 4
                border.color: "white"
            }

            // Compte à rebours, au centre de la zone (ou de l'écran) : chaque chiffre arrive grand et se pose
            Texte {
                id: chiffre
                readonly property rect cadre: root.mode === 0 ? root.zone : Qt.rect(0, 0, calque.width, calque.height)
                x: cadre.x + (cadre.width - width) / 2
                y: cadre.y + (cadre.height - height) / 2
                visible: root.decompte > 0
                text: root.decompte
                color: "white"
                font.pixelSize: Theme.taille.verrou
                font.weight: Theme.poidsFort
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.4)
                onTextChanged: if (visible) arrivee.restart()
                ParallelAnimation {
                    id: arrivee
                    NumberAnimation {
                        target: chiffre
                        property: "scale"
                        from: 1.4
                        to: 1
                        duration: Theme.dureeOuvrir
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: chiffre
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Theme.dureeOuvrir
                        easing.type: Easing.OutCubic
                    }
                }
            }

            // Modifier la zone : un bord ou un coin redimensionne, l'intérieur déplace, ailleurs on trace une nouvelle zone
            MouseArea {
                anchors.fill: parent
                enabled: calque.zone && root.ouvert
                cursorShape: Qt.CrossCursor
                readonly property int prise: 16
                property var bords: ({})
                property rect avant
                property rect precedente
                property point depart

                function borne(v, max) {
                    return Math.max(0, Math.min(max, v));
                }

                onPressed: m => {
                    const z = root.zone;
                    const p = prise;
                    const proche = m.x > z.x - p && m.x < z.right + p && m.y > z.y - p && m.y < z.bottom + p;
                    avant = z;
                    precedente = z;
                    depart = Qt.point(m.x, m.y);
                    bords = {
                        g: proche && Math.abs(m.x - z.x) < p,
                        d: proche && Math.abs(m.x - z.right) < p,
                        h: proche && Math.abs(m.y - z.y) < p,
                        b: proche && Math.abs(m.y - z.bottom) < p
                    };
                    if (bords.g || bords.d || bords.h || bords.b)
                        return;
                    if (proche) {
                        bords = { deplacer: true };
                    } else {
                        avant = Qt.rect(m.x, m.y, 0, 0);
                        bords = { d: true, b: true };
                    }
                }
                onPositionChanged: m => {
                    const W = width, H = height, a = avant;
                    if (bords.deplacer) {
                        root.zone = Qt.rect(borne(a.x + m.x - depart.x, W - a.width), borne(a.y + m.y - depart.y, H - a.height), a.width, a.height);
                        return;
                    }
                    const x = borne(m.x, W), y = borne(m.y, H);
                    const x1 = bords.g ? x : a.x, x2 = bords.d ? x : a.right;
                    const y1 = bords.h ? y : a.y, y2 = bords.b ? y : a.bottom;
                    root.zone = Qt.rect(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1));
                }
                // Un simple clic hors de la zone la garde
                onReleased: if (root.zone.width < 8 || root.zone.height < 8) root.zone = precedente
            }
        }

        // Éclair après une capture réussie : blanc sur la zone (ou l'écran), qui s'efface
        Rectangle {
            id: eclair
            readonly property rect cadre: root.mode === 0 ? root.zone : Qt.rect(0, 0, fenetre.width, fenetre.height)
            x: cadre.x
            y: cadre.y
            width: cadre.width
            height: cadre.height
            color: "white"
            opacity: 0
            function lancer() {
                if (root.mode !== 2)
                    effacement.restart();
            }
            NumberAnimation {
                id: effacement
                target: eclair
                property: "opacity"
                from: 0.8
                to: 0
                duration: Theme.dureeOuvrir
                easing.type: Easing.OutCubic
            }
        }

        // Pipette : viseur partout ; un clic copie la couleur du pixel, Échap annule
        MouseArea {
            anchors.fill: parent
            visible: root.pipette
            cursorShape: Qt.CrossCursor
            onClicked: m => {
                const x = Math.round(root.ecran.x + m.x), y = Math.round(root.ecran.y + m.y);
                root.pipette = false;
                Quickshell.execDetached(["sh", "-c",
                    'c=$(grim -g "$1" -t ppm - | tail -c 3 | od -An -tx1 | tr -d " \\n") && [ -n "$c" ] '
                    + '&& printf "#%s" "$c" | wl-copy && notify-send -a "$2" -i color-select "$3" "#$c"',
                    "sh", x + "," + y + " 1x1", Langue.tr("Capture d’écran"), Langue.tr("Couleur copiée")]);
            }
        }
        Rectangle {
            visible: root.pipette
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 64
            width: aide.width + 2 * Theme.espace.l
            height: 40
            radius: height / 2
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            Texte {
                id: aide
                anchors.centerIn: parent
                text: Langue.tr("Cliquez sur un pixel pour copier sa couleur · Échap pour annuler")
            }
        }


        // Barre d'outils de Windows 11, en bas au centre (64 px du bord) : une pilule (fond des boutons concentrique : 28 − 8 = 20)
        Panneau {
            id: panneau
            ouvert: root.ouvert
            origine: Item.Bottom
            arrondi: height / 2
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 64

            Row {
                padding: Theme.espace.s
                spacing: Theme.espace.s

                Selecteur {
                    modele: root.types
                    choix: root.types.findIndex(t => t.id === root.type)
                    onChoisi: i => root.choisirType(root.types[i].id)
                }
                Separateur {}
                Selecteur {
                    modele: root.modes
                    choix: root.mode
                    interdit: root.fenetreInterdite ? 2 : -1
                    onChoisi: i => root.mode = i
                }
                Separateur {}

                // Image : texte, pipette, pointeur ; vidéo : micro, son du PC
                Outil {
                    visible: root.type === "image"
                    icone: "tool-text"
                    enabled: root.mode !== 2
                    Accessible.name: Langue.tr("Copier le texte")
                    onClicked: root.capturer(true)
                }
                Outil {
                    visible: root.type === "image"
                    icone: "color-select"
                    Accessible.name: Langue.tr("Pipette")
                    onClicked: root.prendrePipette()
                }
                Outil {
                    visible: root.type === "image"
                    icone: "souris"
                    coche: root.pointeur
                    Accessible.name: Langue.tr("Afficher le pointeur")
                    onClicked: root.pointeur = !root.pointeur
                }
                Outil {
                    visible: root.type === "video"
                    icone: "micro"
                    coche: root.micro
                    Accessible.name: Langue.tr("Enregistrer le micro")
                    onClicked: root.micro = !root.micro
                }
                Outil {
                    visible: root.type === "video"
                    icone: "haut-parleurs"
                    coche: root.sonSysteme
                    Accessible.name: Langue.tr("Enregistrer le son du PC")
                    onClicked: root.sonSysteme = !root.sonSysteme
                }
                Separateur {}

                Bouton {
                    id: declencheur
                    height: 40
                    leftPadding: Theme.espace.l
                    rightPadding: Theme.espace.l
                    fond: Theme.accent
                    Accessible.name: texteDeclencheur.text
                    onClicked: root.capturer(false)
                    contentItem: Row {
                        spacing: Theme.espace.s
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            nom: root.type === "video" ? "media-record" : "camera-photo"
                            couleur: Theme.surAccent
                        }
                        Texte {
                            id: texteDeclencheur
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.type === "video" ? Langue.tr("Démarrer") : Langue.tr("Capturer")
                            font.weight: Theme.poidsFort
                            color: Theme.surAccent
                        }
                    }
                }
                Outil {
                    icone: "fermer"
                    Accessible.name: Langue.tr("Fermer")
                    onClicked: root.fermer()
                }
            }
        }
    }

    // Choix exclusifs en pilule ; le fond accent glisse d'un choix à l'autre (250 ms)
    component Selecteur: Item {
        id: selecteur
        property var modele: []
        property int choix: 0
        property int interdit: -1
        signal choisi(int index)
        width: modele.length * 40
        height: 40
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.inactif
        }
        Rectangle {
            x: selecteur.choix * 40
            width: 40
            height: 40
            radius: height / 2
            color: Theme.accent
            Behavior on x {
                Anim {}
            }
        }
        Row {
            Repeater {
                model: selecteur.modele
                Bouton {
                    id: option
                    required property var modelData
                    required property int index
                    width: 40
                    height: 40
                    enabled: index !== selecteur.interdit
                    opacity: enabled ? 1 : 0.4
                    Accessible.name: modelData.titre
                    onClicked: selecteur.choisi(index)
                    contentItem: Item {
                        Icone {
                            anchors.centerIn: parent
                            nom: option.modelData.icone
                            couleur: selecteur.choix === option.index ? Theme.surAccent : Theme.texte
                        }
                    }
                }
            }
        }
    }

    // Bouton rond 40 de la barre d'outils, coché = accent
    component Outil: BoutonRond {
        property bool coche: false
        implicitWidth: 40
        implicitHeight: 40
        fond: coche ? Theme.accent : "transparent"
        opacity: enabled ? 1 : 0.4
    }

    component Separateur: Rectangle {
        anchors.verticalCenter: parent?.verticalCenter
        width: 1
        height: 24
        color: Theme.separateur
    }
}
