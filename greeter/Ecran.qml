import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Un écran du greeter (planche « Écran de connexion ») : la pastille ouverte en carte, en haut au centre.
// En-tête : session, date et heure, éteindre ; puis avatar, nom, mot de passe et message.
// Mot de passe accepté : la carte redevient pastille, puis tout s'efface vers le noir. Les autres écrans n'ont que la pastille.
Item {
    id: root

    property var greeter
    property bool principal: true
    readonly property bool carte: principal && !greeter.depart
    // "" | "session" | "arret"
    property string menu: ""

    // Fond d'écran du shell (recopié dans le dossier thème), sinon la couleur de repli
    Rectangle {
        anchors.fill: parent
        color: Theme.fondRepli
    }
    Image {
        anchors.fill: parent
        source: Theme.fondEcran
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 400
            }
        }
    }

    // Un clic à côté referme le menu
    MouseArea {
        anchors.fill: parent
        onClicked: root.menu = ""
    }

    VerrMaj {
        id: verrMaj
        Component.onCompleted: lire()
    }

    // Entrée en fondu, avec 8 px de descente
    Item {
        id: contenu
        anchors.fill: parent
        opacity: 0
        y: -8
        Component.onCompleted: entree.start()
        ParallelAnimation {
            id: entree
            NumberAnimation {
                target: contenu
                property: "opacity"
                to: 1
                duration: Theme.dureeOuvrir
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: contenu
                property: "y"
                to: 0
                duration: Theme.dureeOuvrir
                easing.type: Easing.OutCubic
            }
        }

        RectangularShadow {
            anchors.fill: boite
            radius: boite.radius
            offset.y: Theme.ombreY
            blur: Theme.ombreFlou
            color: Theme.ombre
        }

        Rectangle {
            id: boite
            x: Math.round((parent.width - width) / 2)
            y: root.carte ? Theme.ecartHaut - 4 : Theme.ecartHaut
            width: root.carte ? 400 : 64
            height: root.carte ? 282 : Theme.hauteurPastille
            radius: root.carte ? Theme.arrondi.panneau : Theme.hauteurPastille / 2
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            // Coupé pendant la fermeture seulement : les menus peuvent dépasser de la carte
            clip: !root.carte

            component Fermeture: NumberAnimation {
                duration: 500
                easing.type: Easing.OutBack
                easing.overshoot: 0.75
            }
            Behavior on y {
                Fermeture {}
            }
            Behavior on width {
                Fermeture {}
            }
            Behavior on height {
                Fermeture {}
            }
            Behavior on radius {
                Fermeture {}
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.menu = ""
            }

            // Date et heure : seule l'heure reste dans la pastille
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.carte ? 4 : 0
                height: Theme.hauteurPastille
                spacing: Theme.espace.s
                Texte {
                    visible: root.carte
                    anchors.verticalCenter: parent.verticalCenter
                    text: Horloge.dateCourte
                    color: Theme.texteSecondaire
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Horloge.heure
                    font.weight: Theme.poidsFort
                }
            }

            Item {
                width: 400
                height: 282
                anchors.horizontalCenter: parent.horizontalCenter
                visible: opacity > 0
                opacity: root.carte ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.dureeFermer
                    }
                }

                // La session qui sera lancée
                Bouton {
                    id: boutonSession
                    visible: root.greeter.sessions.length > 0
                    x: 4
                    y: 4
                    height: 32
                    // La date et l'heure sont au centre : un nom long est coupé avant
                    width: Math.min(implicitWidth, 128)
                    leftPadding: 12
                    rightPadding: 10
                    fond: Theme.bouton
                    Accessible.name: "Session : " + (root.greeter.session?.nom ?? "")
                    onClicked: root.menu = root.menu === "session" ? "" : "session"
                    contentItem: Row {
                        spacing: Theme.espace.s
                        Texte {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 86)
                            text: root.greeter.session?.nom ?? ""
                            font.weight: Theme.poidsFort
                        }
                        Icone {
                            anchors.verticalCenter: parent.verticalCenter
                            nom: "bas"
                            taille: 12
                        }
                    }
                }
                BoutonRond {
                    x: parent.width - width - 4
                    y: 4
                    implicitWidth: 32
                    implicitHeight: 32
                    icone: "eteindre"
                    Accessible.name: "Veille, redémarrer, éteindre"
                    onClicked: root.menu = root.menu === "arret" ? "" : "arret"
                }

                // Avatar : la photo du compte (recopiée de ~/.face) pour l'utilisateur du shell, sinon l'icône
                Item {
                    id: avatar
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 56
                    width: 80
                    height: 80
                    readonly property bool photo: Theme.avatar !== "" && root.greeter.utilisateur?.identifiant === Theme.profil?.identifiant

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Theme.bouton
                        visible: !avatar.photo || image.status !== Image.Ready
                        Icone {
                            anchors.centerIn: parent
                            nom: "utilisateur"
                            taille: 36
                        }
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        visible: avatar.photo && image.status === Image.Ready
                        Image {
                            id: image
                            anchors.fill: parent
                            source: avatar.photo ? Theme.avatar : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(160, 160)
                        }
                    }
                }

                // Nom ; avec plusieurs comptes, ‹ et › passent de l'un à l'autre
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 146
                    height: 28
                    spacing: Theme.espace.s
                    readonly property bool plusieurs: root.greeter.utilisateurs.length > 1

                    BoutonRond {
                        visible: parent.plusieurs
                        implicitWidth: 28
                        implicitHeight: 28
                        fond: "transparent"
                        icone: "gauche"
                        Accessible.name: "Utilisateur précédent"
                        onClicked: root.changerUtilisateur(-1)
                    }
                    Texte {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 260)
                        text: root.greeter.utilisateur?.nom ?? ""
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    BoutonRond {
                        visible: parent.plusieurs
                        implicitWidth: 28
                        implicitHeight: 28
                        fond: "transparent"
                        icone: "droite"
                        Accessible.name: "Utilisateur suivant"
                        onClicked: root.changerUtilisateur(1)
                    }
                }

                ChampMotDePasse {
                    id: champ
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 188
                    width: 336
                    height: 48
                    fond: Theme.bouton
                    occupe: root.greeter.occupe
                    majuscules: verrMaj.actif
                    enErreur: root.greeter.erreur !== ""
                    onTexteChanged: if (texte !== "") root.greeter.erreur = ""
                    onValide: {
                        root.greeter.connecter(texte);
                        texte = "";
                    }
                    Component.onCompleted: if (root.principal) champ.champ.forceActiveFocus()
                    Keys.onReleased: touche => {
                        if (touche.key === Qt.Key_CapsLock)
                            verrMaj.relire();
                    }
                    Keys.onEscapePressed: {
                        champ.texte = "";
                        root.menu = "";
                    }

                    // Échec : le champ tremble (comme GNOME)
                    transform: Translate {
                        id: tremblement
                    }
                    Connections {
                        target: root.greeter
                        function onEchecsChanged() {
                            secousse.restart();
                            champ.champ.forceActiveFocus();
                        }
                    }
                    SequentialAnimation {
                        id: secousse
                        NumberAnimation { target: tremblement; property: "x"; to: -10; duration: 50; easing.type: Easing.OutQuad }
                        NumberAnimation { target: tremblement; property: "x"; to: 8; duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: tremblement; property: "x"; to: -5; duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: tremblement; property: "x"; to: 2; duration: 60; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: tremblement; property: "x"; to: 0; duration: 50; easing.type: Easing.OutQuad }
                    }
                }

                Texte {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 246
                    width: Math.min(implicitWidth, parent.width - 32)
                    text: root.greeter.erreur || (root.greeter.occupe ? "Connexion…" : "Entrée pour se connecter")
                    font.pixelSize: Theme.taille.secondaire
                    font.weight: root.greeter.erreur ? Theme.poidsFort : Theme.poidsNormal
                    color: root.greeter.erreur ? Theme.erreur : Theme.texteSecondaire
                }

                Menu {
                    x: 4
                    ouvert: root.menu === "session"
                    modele: root.greeter.sessions.map((s, i) => ({ texte: s.nom, coche: i === root.greeter.indexSession, choisir: () => root.greeter.indexSession = i }))
                }
                Menu {
                    x: parent.width - width - 4
                    ouvert: root.menu === "arret"
                    modele: [["Mettre en veille", "veille", "suspend"], ["Redémarrer", "redemarrer", "reboot"], ["Éteindre", "eteindre", "poweroff"]].map(([texte, icone, action]) => ({ texte: texte, icone: icone, choisir: () => Quickshell.execDetached(["systemctl", action]) }))
                }
            }
        }
    }

    // Départ vers la session : une fois la carte redevenue pastille, tout s'efface vers le noir
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0
        SequentialAnimation on opacity {
            running: root.greeter.depart
            PauseAnimation {
                duration: 550
            }
            NumberAnimation {
                to: 1
                duration: 300
                easing.type: Easing.InCubic
            }
        }
    }

    function changerUtilisateur(sens) {
        const n = greeter.utilisateurs.length;
        greeter.indexUtilisateur = (greeter.indexUtilisateur + sens + n) % n;
        greeter.erreur = "";
        champ.champ.forceActiveFocus();
    }

    // Menu des sessions ou d'extinction, sous son bouton
    component Menu: Item {
        id: menu
        property var modele: []
        property bool ouvert: false

        y: 40
        z: 1
        width: 220
        height: lignes.height + 12
        opacity: ouvert ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: menu.ouvert ? Theme.dureeOuvrir : Theme.dureeFermer
            }
        }

        RectangularShadow {
            anchors.fill: parent
            radius: Theme.arrondi.bloc
            offset.y: 8
            blur: 24
            color: Theme.ombre
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.arrondi.bloc
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            Column {
                id: lignes
                x: 6
                y: 6
                width: parent.width - 12
                Repeater {
                    model: menu.modele
                    Bouton {
                        id: ligne
                        required property var modelData
                        width: lignes.width
                        height: 36
                        arrondi: Theme.interieur(Theme.arrondi.bloc, 6)
                        Accessible.name: modelData.texte
                        onClicked: {
                            root.menu = "";
                            modelData.choisir();
                        }
                        contentItem: Item {
                            Icone {
                                id: icone
                                visible: !!ligne.modelData.icone
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                nom: ligne.modelData.icone ?? "coche"
                            }
                            Texte {
                                x: icone.visible ? 40 : 12
                                width: parent.width - x - 38
                                anchors.verticalCenter: parent.verticalCenter
                                text: ligne.modelData.texte
                            }
                            Icone {
                                visible: ligne.modelData.coche ?? false
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                nom: "coche"
                                taille: 14
                            }
                        }
                    }
                }
            }
        }
    }
}
