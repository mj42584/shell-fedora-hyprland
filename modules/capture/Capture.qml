import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Outil de capture d'écran (comme GNOME, avec des idées de Windows 11) : Impr. écran ou le bouton Capture du centre de contrôle.
// Zone (modifiable : poignées, déplacement, nouvelle sélection) / Écran / Fenêtre ; Image, Vidéo ou Texte ; pointeur, pipette, son.
// Image : grim (zone, écran) ou Niri (fenêtre active) → presse-papiers + ~/Pictures/Screenshots + notification, puis un éclair.
// Texte : grim + tesseract → presse-papiers. Pipette : clic sur un pixel → « #rrggbb » dans le presse-papiers.
// Vidéo : compte à rebours 3, 2, 1 puis outils/enregistrer.sh (wf-recorder, micro et / ou son du PC) → ~/Videos/Screencasts ;
// arrêt par la pilule d'enregistrement ou Impr. écran.
Scope {
    id: root

    readonly property bool ouvert: Etat.captureOuverte
    readonly property var modes: [
        { icone: "edit-select-all", titre: "Zone" },
        { icone: "video-display", titre: "Écran" },
        { icone: "focus-windows", titre: "Fenêtre" }
    ]
    readonly property var types: [
        { id: "image", icone: "camera-photo", titre: "Image" },
        { id: "video", icone: "camera-video", titre: "Vidéo" },
        { id: "texte", icone: "tool-text", titre: "Copier le texte" }
    ]
    property int mode: 0
    property string type: "image"
    property bool pointeur: false
    property bool micro: false
    property bool sonSysteme: true
    // Fenêtre : image seulement (pas de vidéo d'une fenêtre, comme GNOME ; pas d'OCR d'une fenêtre)
    readonly property bool fenetreInterdite: type !== "image"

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

    function capturer() {
        if ((fenetreInterdite && mode === 2) || (mode === 0 && (zone.width < 8 || zone.height < 8)))
            return;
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

    function horodatage() {
        return Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss");
    }

    // Cible pour grim et wf-recorder : -g "x,y lxh" en coordonnées globales, ou -o sortie
    function cible() {
        if (mode === 1)
            return ["-o", ecran.name];
        const z = zone;
        return ["-g", Math.round(ecran.x + z.x) + "," + Math.round(ecran.y + z.y) + " " + Math.round(z.width) + "x" + Math.round(z.height)];
    }

    // L'outil et le voile doivent avoir disparu avant la capture
    Timer {
        id: declencher
        interval: Theme.dureeFermer + 100
        onTriggered: {
            const home = Quickshell.env("HOME");
            if (root.type === "video") {
                enregistreur.fichier = home + "/Videos/Screencasts/Enregistrement d’écran du " + root.horodatage() + ".mp4";
                const son = root.micro && root.sonSysteme ? "les-deux" : root.micro ? "micro" : root.sonSysteme ? "systeme" : "aucun";
                enregistreur.command = ["sh", Quickshell.shellPath("outils/enregistrer.sh"), enregistreur.fichier, son].concat(root.cible());
                enregistreur.running = true;
            } else if (root.type === "image" && root.mode === 2) {
                Niri.action("ScreenshotWindow", { write_to_disk: true });   // Niri 25.08 : pas de pointeur pour une fenêtre
            } else if (root.type === "image") {
                const f = home + "/Pictures/Screenshots/Capture d’écran du " + root.horodatage() + ".png";
                capture.command = ["sh", "-c",
                    'f="$1"; shift; mkdir -p "${f%/*}" && grim "$@" "$f" && wl-copy -t image/png < "$f" '
                    + '&& notify-send -a "Capture d’écran" -i "$f" "Capture d’écran effectuée" "Copiée dans le presse-papiers et enregistrée dans Images › Screenshots"',
                    "sh", f].concat(root.pointeur ? ["-c"] : []).concat(root.cible());
                capture.running = true;
            } else {
                capture.command = ["sh", "-c",
                    't=$(grim "$@" - | tesseract stdin stdout -l fra+eng 2>/dev/null); '
                    + 'if [ -n "$(printf %s "$t" | tr -d "[:space:]")" ]; then printf %s "$t" | wl-copy '
                    + '&& notify-send -a "Capture d’écran" -i edit-copy "Texte copié" "Collez-le où vous voulez"; '
                    + 'else notify-send -a "Capture d’écran" -i dialog-information "Aucun texte trouvé" "Essayez une zone plus grande"; false; fi',
                    "sh"].concat(root.cible());
                capture.running = true;
            }
        }
    }

    // Capture d'image ou de texte ; un éclair blanc sur la zone quand elle a réussi (comme GNOME)
    Process {
        id: capture
        onExited: code => {
            if (code === 0)
                eclair.lancer();
            else
                console.warn("capture : échec (code " + code + ")");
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
        property string fichier
        property int secondes: 0
        onRunningChanged: if (running) secondes = 0
        // running = false envoie SIGTERM : le script arrête wf-recorder, qui termine le fichier
        onExited: code => {
            if (code === 0)
                Quickshell.execDetached(["notify-send", "-a", "Capture d’écran", "-i", "camera-video", "Enregistrement d’écran effectué", "Enregistré dans Vidéos › Screencasts"]);
            else
                console.warn("capture : l'enregistrement a échoué (code " + code + ")");
        }
    }
    Timer {
        running: enregistreur.running
        interval: 1000
        repeat: true
        onTriggered: enregistreur.secondes++
    }

    // Pilule d'enregistrement : point accent qui pulse, durée, arrêt (en bas au centre, comme l'OSD)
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
        WlrLayershell.namespace: "shell-fedora-niri-enregistrement"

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
            Behavior on opacity {
                Anim {
                    ouverture: enregistreur.running
                }
            }
            Behavior on y {
                Anim {
                    ouverture: enregistreur.running
                }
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
                    SequentialAnimation on opacity {
                        running: enregistreur.running
                        loops: Animation.Infinite
                        NumberAnimation {
                            to: 0.3
                            duration: 600
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 1
                            duration: 600
                            easing.type: Easing.InOutSine
                        }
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
                    Accessible.name: "Arrêter l’enregistrement"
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
        WlrLayershell.namespace: "shell-fedora-niri-capture"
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
                else if (ev.key === Qt.Key_T)
                    root.choisirType(root.type === "texte" ? "image" : "texte");
                else if (ev.key === Qt.Key_C)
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
            Behavior on opacity {
                Anim {
                    ouverture: calque.montre
                }
            }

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
                    + '&& printf "#%s" "$c" | wl-copy && notify-send -a "Capture d’écran" -i color-select "Couleur copiée" "#$c"',
                    "sh", x + "," + y + " 1x1"]);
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
                text: "Cliquez sur un pixel pour copier sa couleur · Échap pour annuler"
            }
        }

        Panneau {
            id: panneau
            ouvert: root.ouvert
            origine: Item.Bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 64

            Column {
                id: contenu
                padding: Theme.espace.m
                spacing: Theme.espace.m
                readonly property real arrondiBouton: Theme.interieur(Theme.arrondi.panneau, Theme.espace.m)
                readonly property int largeurMode: 96

                // Zone / Écran / Fenêtre ; le fond accent glisse d'un choix à l'autre
                Item {
                    width: 3 * contenu.largeurMode + 2 * Theme.espace.s
                    height: 64
                    Rectangle {
                        x: root.mode * (contenu.largeurMode + Theme.espace.s)
                        width: contenu.largeurMode
                        height: parent.height
                        radius: contenu.arrondiBouton
                        color: Theme.accent
                        Behavior on x {
                            Anim {}
                        }
                    }
                    Row {
                        spacing: Theme.espace.s
                        Repeater {
                            model: root.modes
                            Bouton {
                                id: choix
                                required property var modelData
                                required property int index
                                readonly property bool coche: root.mode === index
                                width: contenu.largeurMode
                                height: 64
                                arrondi: contenu.arrondiBouton
                                enabled: !(root.fenetreInterdite && index === 2)
                                opacity: enabled ? 1 : 0.4
                                Accessible.name: modelData.titre
                                onClicked: root.mode = index
                                contentItem: Column {
                                    topPadding: 10
                                    spacing: 6
                                    Icone {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        nom: choix.modelData.icone
                                        taille: 20
                                        couleur: choix.coche ? Theme.surAccent : Theme.texte
                                    }
                                    Texte {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: choix.modelData.titre
                                        font.pixelSize: Theme.taille.secondaire
                                        color: choix.coche ? Theme.surAccent : Theme.texte
                                    }
                                }
                            }
                        }
                    }
                }

                // Image / Vidéo / Texte, bouton de capture, outils du type choisi
                Item {
                    width: 3 * contenu.largeurMode + 2 * Theme.espace.s
                    height: 56

                    Rectangle {
                        id: segments
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3 * 36 + 2 * Theme.espace.xs
                        height: 28 + 2 * Theme.espace.xs
                        radius: height / 2
                        color: Theme.inactif
                        readonly property int index: root.types.findIndex(t => t.id === root.type)
                        Rectangle {
                            x: Theme.espace.xs + segments.index * 36
                            y: Theme.espace.xs
                            width: 36
                            height: 28
                            radius: height / 2
                            color: Theme.accent
                            Behavior on x {
                                Anim {}
                            }
                        }
                        Row {
                            anchors.centerIn: parent
                            Repeater {
                                model: root.types
                                Bouton {
                                    id: genre
                                    required property var modelData
                                    readonly property bool coche: root.type === modelData.id
                                    width: 36
                                    height: 28
                                    Accessible.name: modelData.titre
                                    onClicked: root.choisirType(modelData.id)
                                    contentItem: Item {
                                        Icone {
                                            anchors.centerIn: parent
                                            nom: genre.modelData.icone
                                            couleur: genre.coche ? Theme.surAccent : Theme.texte
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Bouton de capture : anneau, disque plein (image, texte) ou accent (vidéo)
                    Bouton {
                        id: declencheur
                        anchors.centerIn: parent
                        width: 56
                        height: 56
                        Accessible.name: root.type === "video" ? "Enregistrer" : root.type === "texte" ? "Copier le texte" : "Capturer"
                        onClicked: root.capturer()
                        contentItem: Item {
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "transparent"
                                border.width: 3
                                border.color: Theme.texte
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: declencheur.down ? 36 : declencheur.hovered ? 44 : 40
                                height: width
                                radius: width / 2
                                color: root.type === "video" ? Theme.accent : Theme.texte
                                Behavior on width {
                                    NumberAnimation {
                                        duration: 120
                                    }
                                }
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.dureeOuvrir
                                    }
                                }
                            }
                        }
                    }

                    // Image : pipette + pointeur ; texte : pipette ; vidéo : micro + son du PC
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.espace.s
                        BoutonRond {
                            visible: root.type !== "video"
                            icone: "color-select"
                            fond: "transparent"
                            Accessible.name: "Pipette"
                            onClicked: root.prendrePipette()
                        }
                        BoutonRond {
                            visible: root.type === "image"
                            icone: "souris"
                            fond: root.pointeur ? Theme.accent : "transparent"
                            Accessible.name: "Afficher le pointeur"
                            onClicked: root.pointeur = !root.pointeur
                        }
                        BoutonRond {
                            visible: root.type === "video"
                            icone: "micro"
                            fond: root.micro ? Theme.accent : "transparent"
                            Accessible.name: "Enregistrer le micro"
                            onClicked: root.micro = !root.micro
                        }
                        BoutonRond {
                            visible: root.type === "video"
                            icone: "haut-parleurs"
                            fond: root.sonSysteme ? Theme.accent : "transparent"
                            Accessible.name: "Enregistrer le son du PC"
                            onClicked: root.sonSysteme = !root.sonSysteme
                        }
                    }
                }
            }
        }

        // Fermer : posé sur le coin haut droit de l'outil (comme GNOME)
        BoutonRond {
            x: panneau.x + panneau.width - width / 2 - Theme.espace.xs
            y: panneau.y - height / 2 + Theme.espace.xs
            opacity: panneau.opacity
            visible: panneau.visible
            icone: "fermer"
            fond: Theme.panneau
            fondSurvol: Theme.survol
            Accessible.name: "Fermer"
            onClicked: root.fermer()
        }
    }
}
