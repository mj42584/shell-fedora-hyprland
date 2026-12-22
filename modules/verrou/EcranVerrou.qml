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
            if (event.key === Qt.Key_Escape) {
                root.endormir();
                repos.stop();
                event.accepted = true;
            }
        }
        // Verr. Maj : l'état change après la touche, on le relit au relâchement
        Keys.onReleased: event => {
            if (event.key === Qt.Key_CapsLock)
                lireCaps.restart();
        }
        Component.onCompleted: forceActiveFocus()
    }

    // Verr. Maj : QML ne le donne pas ; on demande à Hyprland l'état du clavier principal (les LED de /sys
    // ne suffisent pas : un second clavier, virtuel par exemple, peut garder la sienne allumée).
    Process {
        id: capsLock
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const claviers = JSON.parse(text).keyboards ?? [];
                    const principal = claviers.find(c => c.main) ?? claviers[0];
                    root.majuscules = !!principal?.capsLock;
                } catch (e) {
                    root.majuscules = false;
                }
            }
        }
    }

    Timer {
        id: lireCaps
        interval: 30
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
        Timer {
            id: debutEcran
            interval: 500
            running: true
        }
        onPositionChanged: mouse => {
            // Les mouvements envoyés par le compositeur à l'apparition de l'écran (avant 500 ms) ne comptent pas
            if (dernier.x >= 0 && !debutEcran.running && (mouse.x !== dernier.x || mouse.y !== dernier.y))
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
        // Cachée assez haut pour que son ombre (décalée de 20, floue de 50) ne dépasse pas sous le bord
        y: root.eveil ? Theme.ecartHaut : -Theme.hauteurPastille - Theme.ombreY - Theme.ombreFlou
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

        // Largeur : cadenas 48 ; en saisie, marge 16 + n points (8, écart 6) + 6 + [Verr. Maj 24 + 4, seulement allumé] + œil 24 + 3 + bordures 2,
        // arrondie au pair (centre au pixel près). 21 déc. : la pastille s'élargit D'ABORD, puis le point arrive en fondu.
        // Place du marqueur Verr. Maj, dès le réveil (avec le cadenas aussi) : réservée seulement quand il est allumé
        readonly property real place: root.majuscules && !root.verrou.reussi ? 28 : 0
        // Sa place s'anime avec la largeur (même courbe) : quand il arrive ou part, la zone des points
        // garde sa largeur et les points déjà là ne se cachent pas.
        property real placeAnim: place
        Behavior on placeAnim {
            SmoothedAnimation {
                duration: 180
                velocity: -1
            }
        }
        // Largeur de la pastille hors marqueur Verr. Maj, pour n points
        function largeurPoints(n) {
            return 2 * Math.ceil((45 + 14 * n) / 2);
        }
        function largeurPour(n) {
            return (n <= 0 ? 48 : largeurPoints(n)) + place;
        }
        // En clair : la largeur suit le texte (Adwaita Mono), sans dépasser celle de 16 points ; au-delà, on en voit la fin.
        readonly property real largeur: root.verrou.reussi || root.nb === 0 ? largeurPour(0) : root.revele ? Math.min(largeurPour(16), 2 * Math.ceil((mesure.advanceWidth + 51 + place) / 2)) : largeurPour(root.nbPoints)
        TextMetrics {
            id: mesure
            text: saisie.text
            font.family: Theme.policeMono
            font.pixelSize: Theme.taille.courant
        }
        // Valeur animée, fractionnaire ; la boîte est posée au pixel pair. SmoothedAnimation garde sa vitesse quand
        // la cible change (frappe rapide) : un seul mouvement continu, sans à-coup ni rebond.
        property real largeurAnim: largeur
        Behavior on largeurAnim {
            SmoothedAnimation {
                duration: 180
                velocity: -1
            }
        }

        RectangularShadow {
            anchors.fill: boite
            radius: boite.radius
            offset.y: Theme.ombreY
            blur: Theme.ombreFlou
            color: Theme.ombre
            opacity: root.eveil ? 1 : 0
            Behavior on opacity {
                Anim {
                    ouverture: root.eveil
                }
            }
        }

        Rectangle {
            id: boite
            anchors.horizontalCenter: parent.horizontalCenter
            width: 2 * Math.round(pastille.largeurAnim / 2)
            height: parent.height
            radius: height / 2
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            clip: true

            Icone {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -pastille.placeAnim / 2
                nom: root.verrou.reussi ? "cadenas-ouvert" : "cadenas"
                opacity: root.saisieVisible ? 0 : 1
                Behavior on opacity {
                    Anim {}
                }
            }

            // Verrouillage majuscules : marqueur orange à droite du cadenas, ou avant l'œil pendant la saisie.
            // Comme un point : la pastille s'élargit d'abord, puis il arrive en fondu ; il part tout de suite.
            Rectangle {
                id: majuscules
                anchors.right: parent.right
                anchors.rightMargin: root.saisieVisible ? 31 : 5
                Behavior on anchors.rightMargin {
                    SmoothedAnimation {
                        duration: 180
                        velocity: -1
                    }
                }
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                radius: height / 2
                color: Theme.temoinFond
                Accessible.role: Accessible.Indicator
                Accessible.name: "Verrouillage majuscules activé"
                readonly property bool montre: pastille.place > 0 && pastille.largeurAnim >= pastille.largeur - 1
                opacity: montre ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: majuscules.montre ? 150 : 100
                        easing.type: Easing.OutCubic
                    }
                }
                Icone {
                    anchors.centerIn: parent
                    nom: "majuscules"
                    taille: 14
                    couleur: Theme.temoin
                }
            }

            // L'œil est fixé au bord droit, au-dessus de la zone des points, qui est coupée avant lui.
            Item {
                anchors.fill: parent
                opacity: root.saisieVisible ? 1 : 0
                Behavior on opacity {
                    Anim {}
                }

                // Un point n'apparaît (fondu 150 ms) qu'une fois la pastille assez large pour lui : on voit l'élargissement,
                // puis le point. Effacé, il part tout de suite (100 ms) pendant que la pastille se resserre.
                // La zone est coupée avant Verr. Maj et l'œil : rien ne passe jamais dessous.
                Item {
                    visible: !root.revele
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: oeil.left
                    anchors.rightMargin: 6 + pastille.placeAnim
                    height: parent.height
                    clip: true
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: 16
                            Rectangle {
                                required property int index
                                readonly property bool montre: index < root.nbPoints && pastille.largeurAnim - pastille.placeAnim >= pastille.largeurPoints(index + 1) - 1
                                width: 8
                                height: 8
                                radius: 4
                                color: root.enErreur ? Theme.accent : Theme.texte
                                opacity: montre ? 1 : 0
                                scale: montre ? 1 : 0.6
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: parent.montre ? 150 : 100
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: parent.montre ? 150 : 100
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                    }
                }

                // Mot de passe en clair : même place ; trop long, on en voit la fin (ce qu'on vient de taper)
                Item {
                    visible: root.revele
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: oeil.left
                    anchors.rightMargin: 6 + pastille.placeAnim
                    height: parent.height
                    clip: true
                    Texte {
                        x: Math.min(0, parent.width - implicitWidth)
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideNone
                        text: saisie.text
                        font.family: Theme.policeMono
                        color: root.enErreur ? Theme.accent : Theme.texte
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
