import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Outil de capture d'écran (comme GNOME) : Impr. écran ou le bouton Capture du centre de contrôle.
// Zone (modifiable : poignées, déplacement, nouvelle sélection) / Écran / Fenêtre ; Image ou Vidéo ; pointeur.
// Image : grim (zone, écran) ou Niri (fenêtre active), copiée dans le presse-papiers et enregistrée
// dans ~/Pictures/Screenshots. Vidéo : wf-recorder dans ~/Videos/Screencasts, arrêt par la pilule
// d'enregistrement ou Impr. écran.
Scope {
    id: root

    readonly property bool ouvert: Etat.captureOuverte
    readonly property var modes: [
        { icone: "edit-select-all", titre: "Zone" },
        { icone: "video-display", titre: "Écran" },
        { icone: "focus-windows", titre: "Fenêtre" }
    ]
    property int mode: 0
    property bool video: false
    property bool pointeur: false
    // Pas de vidéo d'une fenêtre (comme GNOME)
    readonly property bool fenetreInterdite: video && mode === 2

    // Écran figé à l'ouverture ; zone en coordonnées de cet écran, gardée d'une fois sur l'autre (comme GNOME)
    property var ecran: Etat.ecranActif
    property rect zone: Qt.rect(0, 0, 0, 0)

    onOuvertChanged: {
        if (!ouvert)
            return;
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
    }

    function capturer() {
        if (fenetreInterdite || (mode === 0 && (zone.width < 8 || zone.height < 8)))
            return;
        fermer();
        declencher.restart();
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

    // L'outil doit avoir disparu avant la capture
    Timer {
        id: declencher
        interval: Theme.dureeFermer + 100
        onTriggered: {
            const home = Quickshell.env("HOME");
            if (root.video) {
                enregistreur.fichier = home + "/Videos/Screencasts/Enregistrement d’écran du " + root.horodatage() + ".mp4";
                enregistreur.command = ["sh", "-c", 'mkdir -p "${1%/*}" && exec wf-recorder -f "$@"', "sh", enregistreur.fichier].concat(root.cible());
                enregistreur.running = true;
            } else if (root.mode === 2) {
                Niri.action("ScreenshotWindow", { write_to_disk: true });   // Niri 25.08 : pas de pointeur pour une fenêtre
            } else {
                const f = home + "/Pictures/Screenshots/Capture d’écran du " + root.horodatage() + ".png";
                Quickshell.execDetached(["sh", "-c",
                    'f="$1"; shift; mkdir -p "${f%/*}" && grim "$@" "$f" && wl-copy -t image/png < "$f" '
                    + '&& notify-send -a "Capture d’écran" -i "$f" "Capture d’écran effectuée" "Copiée dans le presse-papiers et enregistrée dans Images › Screenshots"',
                    "sh", f].concat(root.pointeur ? ["-c"] : []).concat(root.cible()));
            }
        }
    }

    // ---- Enregistrement vidéo ----
    Process {
        id: enregistreur
        property string fichier
        property int secondes: 0
        onRunningChanged: if (running) secondes = 0
        // running = false envoie SIGTERM : wf-recorder termine le fichier proprement
        onExited: code => {
            if (code === 0)
                Quickshell.execDetached(["notify-send", "-a", "Capture d’écran", "-i", "camera-video", "Enregistrement d’écran effectué", "Enregistré dans Vidéos › Screencasts"]);
            else
                console.warn("capture : wf-recorder a échoué (code " + code + ")");
        }
    }
    Timer {
        running: enregistreur.running
        interval: 1000
        repeat: true
        onTriggered: enregistreur.secondes++
    }

    // Pilule d'enregistrement : point accent, durée, arrêt (en bas au centre, comme l'OSD)
    PanelWindow {
        screen: root.ecran
        visible: enregistreur.running
        anchors.bottom: true
        margins.bottom: 64
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: pilule.width
        implicitHeight: pilule.height
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "shell-fedora-niri-enregistrement"

        Rectangle {
            id: pilule
            width: ligne.width + 2 * Theme.espace.s
            height: 48
            radius: height / 2
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure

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

        screen: root.ecran
        visible: root.ouvert || panneau.opacity > 0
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
        WlrLayershell.keyboardFocus: root.ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // Clavier (comme GNOME) : ← / → mode, V image ou vidéo, P pointeur, Entrée ou Espace capture, Échap ferme
        Item {
            id: clavier
            focus: true
            Keys.onEscapePressed: root.fermer()
            Keys.onLeftPressed: root.mode = (root.mode + 2) % 3
            Keys.onRightPressed: root.mode = (root.mode + 1) % 3
            Keys.onReturnPressed: root.capturer()
            Keys.onEnterPressed: root.capturer()
            Keys.onSpacePressed: root.capturer()
            Keys.onPressed: ev => {
                if (ev.key === Qt.Key_P)
                    root.pointeur = !root.pointeur;
                else if (ev.key === Qt.Key_V)
                    root.video = !root.video;
                else
                    return;
                ev.accepted = true;
            }
        }

        // Zone : assombri autour, cadre et poignées ; écran entier : un cadre
        Item {
            id: calque
            anchors.fill: parent
            opacity: root.ouvert ? 1 : 0
            Behavior on opacity {
                Anim {
                    ouverture: root.ouvert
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

                // Zone / Écran / Fenêtre
                Row {
                    spacing: Theme.espace.s
                    Repeater {
                        model: root.modes
                        Bouton {
                            id: choix
                            required property var modelData
                            required property int index
                            readonly property bool coche: root.mode === index
                            width: 80
                            height: 64
                            arrondi: contenu.arrondiBouton
                            fond: coche ? Theme.accent : "transparent"
                            enabled: !(root.video && index === 2)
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

                // Image ou vidéo, bouton de capture, pointeur
                Item {
                    width: 3 * 80 + 2 * Theme.espace.s
                    height: 56

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2 * 40 + 2 * Theme.espace.xs
                        height: 28 + 2 * Theme.espace.xs
                        radius: height / 2
                        color: Theme.inactif
                        Row {
                            anchors.centerIn: parent
                            Repeater {
                                model: [
                                    { video: false, icone: "camera-photo", titre: "Image" },
                                    { video: true, icone: "camera-video", titre: "Vidéo" }
                                ]
                                Bouton {
                                    id: type
                                    required property var modelData
                                    readonly property bool coche: root.video === modelData.video
                                    width: 40
                                    height: 28
                                    fond: coche ? Theme.accent : "transparent"
                                    Accessible.name: modelData.titre
                                    onClicked: {
                                        root.video = modelData.video;
                                        if (root.video && root.mode === 2)
                                            root.mode = 0;
                                    }
                                    contentItem: Item {
                                        Icone {
                                            anchors.centerIn: parent
                                            nom: type.modelData.icone
                                            couleur: type.coche ? Theme.surAccent : Theme.texte
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Bouton de capture : anneau, disque plein (image) ou accent (vidéo)
                    Bouton {
                        id: declencheur
                        anchors.centerIn: parent
                        width: 56
                        height: 56
                        Accessible.name: root.video ? "Enregistrer" : "Capturer"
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
                                width: declencheur.hovered ? 44 : 40
                                height: width
                                radius: width / 2
                                color: root.video ? Theme.accent : Theme.texte
                                Behavior on width {
                                    NumberAnimation {
                                        duration: 120
                                    }
                                }
                            }
                        }
                    }

                    // Pointeur dans la capture (image écran ou zone)
                    BoutonRond {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        icone: "souris"
                        fond: root.pointeur ? Theme.accent : "transparent"
                        Accessible.name: "Afficher le pointeur"
                        onClicked: root.pointeur = !root.pointeur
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
