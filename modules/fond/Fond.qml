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
    WlrLayershell.namespace: "shell-fedora-hyprland-fond"

    // Deux images qui alternent : « dessus » reçoit le nouveau fond et apparaît en fondu
    property Image dessous: a
    property Image dessus: b

    readonly property string voulu: Theme.source(Theme.fondEcran)
    onVouluChanged: changer()
    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", dossierCache]);
        changer();
    }

    // Copie du fond à la taille de l'écran : au démarrage de la session, elle se décode bien plus vite
    // que l'original (souvent un gros JPEG), ce qui raccourcit le noir après l'écran de connexion.
    // shortcut: la copie ne voit pas qu'un fichier est modifié sous le même nom ; effacer ~/.cache/shell-fedora-hyprland/fond si besoin.
    readonly property string dossierCache: Theme.dossierCopiesFond
    // Taille de l'écran, connue dès la création (celle de la fenêtre ne l'est qu'après coup)
    readonly property size taillePixels: Qt.size(Math.round(modelData.width * modelData.devicePixelRatio), Math.round(modelData.height * modelData.devicePixelRatio))
    function cache(source) {
        return dossierCache + "/" + Qt.md5(source + "|" + modelData.name) + ".jpg"; // même nom que Theme.copieFond
    }
    property bool premiere: true

    function changer() {
        sansImage = voulu === "";
        if (dessous.voulu === voulu) {
            // Revenu au fond affiché : un autre, encore en chargement, ne doit plus arriver
            dessus.voulu = "";
            dessus.source = "";
            return;
        }
        dessus.opacity = 0;
        dessus.voulu = voulu;
        dessus.source = ""; // si c'était déjà cette image, le statut doit repasser par Ready
        // Premier affichage : la copie d'abord ; si elle manque, l'original (et on fera la copie)
        dessus.depuisCache = premiere && voulu !== "";
        dessus.source = dessus.depuisCache ? "file://" + cache(voulu) : voulu;
    }

    component Calque: Image {
        id: calque
        property string voulu: ""
        property bool depuisCache: false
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
                // La toute première image arrive au rythme d'ouverture du shell, un changement de fond plus lentement
                duration: fenetre.premiere ? Theme.dureeOuvrir : Theme.dureeLente
                easing.type: Easing.InOutQuad
            }
        }
        // Image illisible : on garde l'ancienne
        onStatusChanged: {
            // Pas encore de copie : on charge l'original
            if (calque === fenetre.dessus && depuisCache && status === Image.Error) {
                depuisCache = false;
                source = voulu;
                return;
            }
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
            fenetre.premiere = false;
            if (!depuisCache && source.toString().startsWith("file://"))
                copie.start();
        }
    }

    // Écrit la copie une fois le fondu fini (l'image est alors entièrement opaque)
    Timer {
        id: copie
        interval: 800
        onTriggered: {
            const calque = fenetre.dessous;
            const chemin = fenetre.cache(calque.voulu);
            calque.grabToImage(r => {
                r.saveToFile(chemin);
                // Les copies des fonds précédents ne servent plus
                Quickshell.execDetached(["sh", Quickshell.shellPath("outils/garder.sh"), fenetre.dossierCache].concat(Quickshell.screens.map(e => Theme.copieFond(e.name).split("/").pop())));
            }, fenetre.taillePixels);
        }
    }

    Calque {
        id: a
    }
    Calque {
        id: b
    }
}
