import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Un écran du greeter : même composition que l'ancien verrouillage (avant le verrouillage épuré du 20 déc.).
// Date, heure 120 px ; avatar, nom, champ mot de passe, message ;
// en bas à gauche la session, en bas à droite éteindre.
Item {
    id: root

    property var greeter
    property bool principal: true

    // Fond d'écran du shell (recopié dans le dossier thème), sinon la couleur de repli
    Rectangle {
        anchors.fill: parent
        color: Theme.fondRepli
    }
    Image {
        id: fond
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
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    // Tout le contenu entre en fondu (8 px de montée) et repart en fondu au lancement de la session
    Item {
        id: contenu
        anchors.fill: parent
        opacity: 0
        transform: Translate {
            id: montee
            y: 8
        }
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
                target: montee
                property: "y"
                to: 0
                duration: Theme.dureeOuvrir
                easing.type: Easing.OutCubic
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.18

            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Horloge.dateLongue
                font.pixelSize: Theme.taille.libelle
                font.weight: Theme.poidsFort
                color: Qt.rgba(1, 1, 1, 0.85)
            }
            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Horloge.heure
                font.pixelSize: Theme.taille.verrou
                font.weight: Theme.poidsFort
                color: "#FFFFFF"
            }
        }

        Column {
            visible: root.principal
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.56
            spacing: Theme.espace.m

            // Avatar : la photo du compte (recopiée de ~/.face) pour l'utilisateur du shell, sinon l'icône
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                height: 96
                readonly property bool photo: Theme.avatar !== "" && root.greeter.utilisateur?.identifiant === Theme.profil?.identifiant

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.rgba(1, 1, 1, 0.12)
                    visible: !parent.photo || image.status !== Image.Ready
                    Icone {
                        anchors.centerIn: parent
                        nom: "utilisateur"
                        taille: 40
                        couleur: "#FFFFFF"
                    }
                }
                ClippingRectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    visible: parent.photo && image.status === Image.Ready
                    Image {
                        id: image
                        anchors.fill: parent
                        source: parent.parent.photo ? Theme.avatar : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(192, 192)
                    }
                }
            }

            // Nom ; avec plusieurs comptes, ‹ et › passent de l'un à l'autre
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.espace.s
                readonly property bool plusieurs: root.greeter.utilisateurs.length > 1

                Bouton {
                    visible: parent.plusieurs
                    width: 28
                    height: 28
                    fondSurvol: Qt.rgba(1, 1, 1, 0.15)
                    Accessible.name: "Utilisateur précédent"
                    onClicked: root.changerUtilisateur(-1)
                    contentItem: Item {
                        Icone {
                            anchors.centerIn: parent
                            nom: "gauche"
                            couleur: "#FFFFFF"
                        }
                    }
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.greeter.utilisateur?.nom ?? ""
                    font.pixelSize: Theme.taille.libelle + 3
                    font.weight: Theme.poidsFort
                    color: "#FFFFFF"
                }
                Bouton {
                    visible: parent.plusieurs
                    width: 28
                    height: 28
                    fondSurvol: Qt.rgba(1, 1, 1, 0.15)
                    Accessible.name: "Utilisateur suivant"
                    onClicked: root.changerUtilisateur(1)
                    contentItem: Item {
                        Icone {
                            anchors.centerIn: parent
                            nom: "droite"
                            couleur: "#FFFFFF"
                        }
                    }
                }
            }

            ChampMotDePasse {
                id: champ
                anchors.horizontalCenter: parent.horizontalCenter
                fond: Theme.voile
                occupe: root.greeter.occupe
                onValide: {
                    root.greeter.connecter(texte);
                    texte = "";
                }
                Component.onCompleted: if (root.principal) champ.champ.forceActiveFocus()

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

                Keys.onEscapePressed: {
                    champ.texte = "";
                    menuSession.visible = false;
                    menuEteindre.visible = false;
                }
            }

            Texte {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.greeter.erreur || (root.greeter.occupe ? "Connexion…" : "Entrée pour se connecter")
                font.pixelSize: Theme.taille.secondaire
                font.weight: root.greeter.erreur ? Theme.poidsFort : Theme.poidsNormal
                color: root.greeter.erreur ? Theme.erreur : Qt.rgba(1, 1, 1, 0.8)
            }
        }

        // Bas gauche : la session qui sera lancée (clic : la liste)
        Bouton {
            id: boutonSession
            visible: root.principal && root.greeter.sessions.length > 0
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Theme.espace.xl
            height: 36
            leftPadding: 14
            rightPadding: 10
            fond: Theme.voile
            fondSurvol: Qt.rgba(1, 1, 1, 0.10)
            Accessible.name: "Session : " + (root.greeter.session?.nom ?? "")
            onClicked: {
                menuEteindre.visible = false;
                menuSession.visible = !menuSession.visible;
            }
            contentItem: Row {
                spacing: Theme.espace.s
                Icone {
                    anchors.verticalCenter: parent.verticalCenter
                    nom: "video-display"
                    couleur: "#FFFFFF"
                }
                Texte {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.greeter.session?.nom ?? ""
                    color: "#FFFFFF"
                }
                Icone {
                    anchors.verticalCenter: parent.verticalCenter
                    nom: "bas"
                    taille: 12
                    couleur: Qt.rgba(1, 1, 1, 0.8)
                    rotation: menuSession.visible ? 180 : 0
                    Behavior on rotation {
                        NumberAnimation {
                            duration: Theme.dureeFermer
                        }
                    }
                }
            }
        }

        Menu {
            id: menuSession
            anchors.left: parent.left
            anchors.leftMargin: Theme.espace.xl
            modele: root.greeter.sessions.map((s, i) => ({
                        texte: s.nom,
                        coche: i === root.greeter.indexSession,
                        valeur: i
                    }))
            onChoisi: valeur => root.greeter.indexSession = valeur
        }

        // Bas droite : éteindre
        BoutonRond {
            id: boutonEteindre
            visible: root.principal
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.espace.xl
            fond: Theme.voile
            fondSurvol: Qt.rgba(1, 1, 1, 0.10)
            icone: "eteindre"
            Accessible.name: "Éteindre"
            onClicked: {
                menuSession.visible = false;
                menuEteindre.visible = !menuEteindre.visible;
            }
        }

        Menu {
            id: menuEteindre
            anchors.right: parent.right
            anchors.rightMargin: Theme.espace.xl
            modele: [
                {
                    texte: "Mettre en veille",
                    valeur: "suspend"
                },
                {
                    texte: "Redémarrer",
                    valeur: "reboot"
                },
                {
                    texte: "Éteindre",
                    valeur: "poweroff"
                }
            ]
            onChoisi: valeur => Quickshell.execDetached(["systemctl", valeur])
        }
    }

    // Départ vers la session : tout s'efface vers le noir
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.greeter.depart ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 300
                easing.type: Easing.InCubic
            }
        }
    }

    // Un clic à côté referme les menus
    TapHandler {
        onTapped: {
            menuSession.visible = false;
            menuEteindre.visible = false;
        }
    }

    function changerUtilisateur(sens) {
        const n = greeter.utilisateurs.length;
        greeter.indexUtilisateur = (greeter.indexUtilisateur + sens + n) % n;
        greeter.erreur = "";
        champ.champ.forceActiveFocus();
    }

    // Menu des sessions ou d'extinction, posé au-dessus de son bouton (comme celui du verrouillage)
    component Menu: Rectangle {
        id: menu
        property var modele: []
        signal choisi(var valeur)

        visible: false
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.espace.xl + 36 + Theme.espace.s
        width: 240
        height: colonne.implicitHeight + 16
        radius: Theme.arrondi.bloc
        color: Theme.panneau
        border.width: 1
        border.color: Theme.panneauBordure
        opacity: visible ? 1 : 0
        scale: visible ? 1 : 0.96
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.dureeOuvrir
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.dureeOuvrir
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: colonne
            x: 8
            y: 8
            width: parent.width - 16
            Repeater {
                model: menu.modele
                Bouton {
                    required property var modelData
                    width: colonne.width
                    height: 36
                    arrondi: Theme.interieur(Theme.arrondi.bloc, 8)
                    leftPadding: 12
                    rightPadding: 12
                    onClicked: {
                        menu.visible = false;
                        menu.choisi(modelData.valeur);
                    }
                    contentItem: Item {
                        Texte {
                            anchors.left: parent.left
                            anchors.right: coche.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.texte
                        }
                        Icone {
                            id: coche
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            nom: "coche"
                            visible: modelData.coche ?? false
                            couleur: Theme.accent
                        }
                    }
                }
            }
        }
    }
}
