import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// Fond d'écran d'un écran, sur la couche du fond (remplace swaybg).
// Au changement, la nouvelle image apparaît en fondu par-dessus l'ancienne une fois chargée.
PanelWindow {
    id: fenetre

    required property ShellScreen modelData
    screen: modelData

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    // Noir jusqu'à la première image : la session sort en fondu du noir où l'écran de connexion s'est effacé
    property bool sansImage: false
    color: sansImage ? Theme.fondRepli : "black"
    WlrLayershell.layer: WlrLayer.Background
    // Vue d'ensemble de Niri : layer-rule « place-within-backdrop » + espaces de travail transparents (docs/niri.md)
    WlrLayershell.namespace: "shell-fedora-niri-fond"

    // Deux images qui alternent : « dessus » reçoit le nouveau fond et apparaît en fondu
    property Image dessous: a
    property Image dessus: b

    readonly property string voulu: Theme.source(Theme.fondEcran)
    onVouluChanged: changer()
    Component.onCompleted: changer()

    function changer() {
        sansImage = voulu === "";
        if (dessous.source.toString() === voulu)
            return;
        dessus.opacity = 0;
        dessus.source = ""; // si c'était déjà cette image, le statut doit repasser par Ready
        dessus.source = voulu;
    }

    component Calque: Image {
        id: calque
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // Décodée à la taille de l'écran : pas d'image 8K gardée en mémoire
        sourceSize: Qt.size(fenetre.width * (fenetre.screen?.devicePixelRatio ?? 1), fenetre.height * (fenetre.screen?.devicePixelRatio ?? 1))
        opacity: 0
        // Seule l'image qui arrive se fond ; celle qu'on cache disparaît d'un coup (elle est dessous)
        Behavior on opacity {
            enabled: fenetre.dessous === calque
            NumberAnimation {
                duration: 600
                easing.type: Easing.InOutQuad
            }
        }
        // Image illisible : on garde l'ancienne
        onStatusChanged: {
            if (calque === fenetre.dessus && status === Image.Error && fenetre.dessous.status !== Image.Ready)
                fenetre.sansImage = true;
            if (calque !== fenetre.dessus || status !== Image.Ready)
                return;
            const ancien = fenetre.dessous;
            fenetre.dessous = calque;
            fenetre.dessus = ancien;
            calque.z = 1;
            ancien.z = 0;
            calque.opacity = 1;
        }
    }

    Calque {
        id: a
    }
    Calque {
        id: b
    }
}
