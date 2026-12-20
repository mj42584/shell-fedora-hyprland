import QtQuick
import QtQuick.Effects
import Quickshell.Io
import qs
import qs.services
import qs.composants

// Écran de verrouillage épuré (20 déc., planche « Verrouillage épuré ») : le fond d'écran seul.
// Souris ou touche : la pastille descend à sa place (8 px) avec un cadenas ; on tape, des points remplacent le cadenas ;
// l'œil affiche ou masque le mot de passe ; erreur : vibration et points à l'accent. 10 s sans rien : la pastille remonte.
Item {
    id: root

    property var verrou

    property bool eveil: false
    property bool revele: false
    property bool enErreur: false
    property bool majuscules: false
    readonly property int nb: saisie.text.length
    readonly property bool saisieVisible: nb > 0 && !verrou.reussi

    function reveil() {
        if (verrou.reussi)
            return;
        if (!eveil)
            capsLock.running = true;
        eveil = true;
        repos.restart();
    }
    function endormir() {
        eveil = false;
        revele = false;
        saisie.text = "";
    }
    function valider() {
        if (saisie.text === "" || verrou.verification || enErreur || verrou.reussi)
            return;
        verrou.motDePasse = saisie.text;
        verrou.deverrouiller();
    }

    property var ecran

    // Le fond est décodé AVANT la première image de l'écran verrouillé (sinon on voit la couleur unie un instant) :
    // chargement synchrone, depuis la copie à la taille de l'écran que fait modules/fond/Fond.qml (bien plus rapide).
    readonly property string fondVoulu: Theme.source(Theme.fondEcran)
    readonly property string fondCopie: Theme.copieFond(ecran?.name ?? "")
    Image {
        anchors.fill: parent
        source: root.fondCopie || root.fondVoulu
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        sourceSize: Qt.size(root.width * (root.ecran?.devicePixelRatio ?? 1), root.height * (root.ecran?.devicePixelRatio ?? 1))
        // Pas encore de copie : l'original
        onStatusChanged: if (status === Image.Error && source.toString() !== root.fondVoulu) source = root.fondVoulu
    }

    // Saisie invisible : elle a le clavier dès l'affichage ; la première touche réveille ET compte.
    TextInput {
        id: saisie
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: root.verrou.verification || root.enErreur || root.verrou.reussi
        Accessible.name: "Mot de passe"
        Accessible.description: root.verrou.panne ? root.verrou.erreur : (root.enErreur ? "Mot de passe incorrect" : "Session verrouillée")
        onTextChanged: if (text !== "") root.reveil()
        onAccepted: root.valider()
        Keys.onPressed: event => {
            root.reveil();
            // La LED change après la touche : on la relit un instant plus tard
            if (event.key === Qt.Key_CapsLock)
                lireCaps.restart();
            if (event.key === Qt.Key_Escape) {
                root.endormir();
                repos.stop();
                event.accepted = true;
            }
        }
        Component.onCompleted: forceActiveFocus()
    }

    // Verr. Maj : QML ne le donne pas, on lit la LED du clavier à chaque touche.
    Process {
        id: capsLock
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.majuscules = text.split("\n").some(l => Number(l) > 0)
        }
    }

    Timer {
        id: lireCaps
        interval: 50
        onTriggered: capsLock.running = true
    }

    Timer {
        id: repos
        interval: 10000
        running: root.eveil && !root.verrou.verification
        onTriggered: root.endormir()
    }

    // Mauvais mot de passe : vibration, points à l'accent, puis ils s'effacent et le cadenas revient.
    Connections {
        target: root.verrou
        function onErreurChanged() {
            if (root.verrou.erreur === "" || root.verrou.panne)
                return;
            root.enErreur = true;
            vibration.restart();
            effacer.restart();
        }
    }
    Timer {
        id: effacer
        interval: 800
        onTriggered: {
            root.enErreur = false;
            saisie.text = "";
            root.reveil();
        }
    }

    // Souris : un vrai mouvement réveille (l'entrée du pointeur à l'affichage ne compte pas).
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        property point dernier: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            if (dernier.x >= 0 && (mouse.x !== dernier.x || mouse.y !== dernier.y))
                root.reveil();
            dernier = Qt.point(mouse.x, mouse.y);
        }
        onPressed: {
            root.reveil();
            saisie.forceActiveFocus();
        }
    }

    // La pastille
    Item {
        id: pastille
        anchors.horizontalCenter: parent.horizontalCenter
        width: boite.width
        height: Theme.hauteurPastille
        y: root.eveil ? Theme.ecartHaut : -Theme.hauteurPastille - Theme.ombreFlou
        Behavior on y {
            NumberAnimation {
                // Descente au ressort de la pastille, remontée au rythme de fermeture
                duration: root.eveil ? 700 : Theme.dureeOuvrir
                easing.type: root.eveil ? Easing.OutBack : Easing.InCubic
                easing.overshoot: 0.75
            }
        }

        transform: Translate {
            id: decalage
        }
        SequentialAnimation {
            id: vibration
            // 400 ms, amplitude décroissante
            NumberAnimation { target: decalage; property: "x"; to: -10; duration: 57 }
            NumberAnimation { target: decalage; property: "x"; to: 9; duration: 57 }
            NumberAnimation { target: decalage; property: "x"; to: -7; duration: 57 }
            NumberAnimation { target: decalage; property: "x"; to: 5; duration: 57 }
            NumberAnimation { target: decalage; property: "x"; to: -3; duration: 57 }
            NumberAnimation { target: decalage; property: "x"; to: 1; duration: 57 }
            NumberAnimation { target: decalage; property: "x"; to: 0; duration: 58 }
        }

        // Largeur : cadenas 48 ; en saisie, marge 16 + points (8, écart 6) ou texte + Verr. Maj 20 + œil 24 et ses marges.
        readonly property real contenu: Math.min(root.revele ? mesure.advanceWidth : root.nbPoints * 8 + (root.nbPoints - 1) * 6, 16 * 14 - 6)
        readonly property real largeur: root.saisieVisible ? 16 + contenu + (root.majuscules ? 20 : 0) + 6 + 24 + 3 + 2 : 48

        RectangularShadow {
            anchors.fill: boite
            radius: boite.radius
            offset.y: Theme.ombreY
            blur: Theme.ombreFlou
            color: Theme.ombre
        }

        Rectangle {
            id: boite
            anchors.horizontalCenter: parent.horizontalCenter
            width: pastille.largeur
            height: parent.height
            radius: height / 2
            color: Theme.pastille
            border.width: 1
            border.color: Theme.panneauBordure
            clip: true
            // Ressort qui garde sa vitesse quand la cible change (une touche toutes les ~100 ms) :
            // la pastille s'élargit d'un seul mouvement, sans repartir de zéro à chaque point.
            Behavior on width {
                SpringAnimation {
                    spring: 4
                    damping: 0.4
                    epsilon: 0.25
                }
            }

            Icone {
                anchors.centerIn: parent
                nom: root.verrou.reussi ? "cadenas-ouvert" : "cadenas"
                opacity: root.saisieVisible ? 0 : 1
                Behavior on opacity {
                    Anim {}
                }
            }

            // L'œil est fixé au bord droit, au-dessus de la zone des points, qui est coupée avant lui.
            Item {
                anchors.fill: parent
                opacity: root.saisieVisible ? 1 : 0
                Behavior on opacity {
                    Anim {}
                }

                Item {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: oeil.left
                    anchors.rightMargin: 6
                    height: parent.height
                    clip: true

                    // Calés à gauche : chaque point s'ajoute à droite, dans le sens de l'écriture.
                    // Plus large que la place (pastille encore étroite, long mot de passe en clair) : on voit la fin, ce qu'on vient de taper.
                    Row {
                        // Largeur FINALE de la place, pas celle qui s'anime : sinon les points sautent à gauche à chaque touche.
                        x: Math.min(0, pastille.contenu + (root.majuscules ? 20 : 0) - width)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Texte {
                            visible: root.revele
                            anchors.verticalCenter: parent.verticalCenter
                            text: saisie.text
                            font.family: Theme.policeMono
                            color: root.enErreur ? Theme.accent : Theme.texte
                        }
                        // 16 points créés une fois, montrés au fil de la saisie (un modèle qui change les recrée tous)
                        Repeater {
                            model: 16
                            Rectangle {
                                required property int index
                                readonly property bool montre: !root.revele && index < root.nbPoints
                                visible: montre || scale > 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8
                                height: 8
                                radius: 4
                                color: root.enErreur ? Theme.accent : Theme.texte
                                scale: montre ? 1 : 0
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Theme.dureeFermer
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                        Icone {
                            visible: root.majuscules
                            anchors.verticalCenter: parent.verticalCenter
                            nom: "majuscules"
                            taille: 14
                            couleur: Theme.texteDiscret
                        }
                    }
                }

                Rectangle {
                    id: oeil
                    anchors.right: parent.right
                    anchors.rightMargin: 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    radius: height / 2
                    color: zoneOeil.containsMouse ? Theme.zoneSurvol : "transparent"
                    Accessible.role: Accessible.Button
                    Accessible.name: root.revele ? "Masquer le mot de passe" : "Afficher le mot de passe"
                    Icone {
                        anchors.centerIn: parent
                        nom: root.revele ? "oeil-barre" : "oeil"
                        couleur: Theme.texteDiscret
                    }
                    MouseArea {
                        id: zoneOeil
                        anchors.fill: parent
                        enabled: root.saisieVisible
                        hoverEnabled: true
                        onClicked: {
                            root.revele = !root.revele;
                            root.reveil();
                            saisie.forceActiveFocus();
                        }
                    }
                }
            }
        }
    }
    readonly property int nbPoints: Math.min(nb, 16)

    TextMetrics {
        id: mesure
        text: saisie.text
        font.family: Theme.policeMono
        font.pixelSize: Theme.taille.courant
    }

    // PAM inutilisable : seul cas où l'on écrit quelque chose, sous la pastille.
    Rectangle {
        visible: root.verrou.panne && root.eveil
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.ecartHaut + Theme.hauteurPastille + Theme.espace.s
        width: message.implicitWidth + 2 * Theme.espace.l
        height: Theme.hauteurPastille
        radius: height / 2
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        Texte {
            id: message
            anchors.centerIn: parent
            text: root.verrou.erreur
            font.pixelSize: Theme.taille.secondaire
            color: Theme.erreur
        }
    }
}
