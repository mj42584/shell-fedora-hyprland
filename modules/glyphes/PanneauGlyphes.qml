import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.composants

// Super+V : presse-papiers, émojis et caractères en un seul panneau (façon Win+V de Windows 11, et l'extension Glyphous).
// Panneau centré 400 px, comme le lanceur : onglets segmentés, champ de recherche, puis l'historique ou une grille.
// ↵ ou clic : colle / insère dans la fenêtre active ; Ctrl+C copie seulement ; Échap ferme.
PanelWindow {
    id: fenetre

    readonly property string onglet: Etat.glyphes
    readonly property bool ouvert: onglet !== ""
    readonly property bool surGrille: onglet === "emojis" || onglet === "caracteres"
    readonly property var onglets: [["presse", "Presse-papiers"], ["emojis", "Émojis"], ["caracteres", "Caractères"]]

    screen: Etat.ecranActif
    visible: ouvert || panneau.opacity > 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-niri-glyphes"
    WlrLayershell.keyboardFocus: ouvert ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Super+V : presse ; Super+. (facultatif) : emojis. Un second appui sur le même onglet ferme.
    IpcHandler {
        target: "glyphes"
        function basculer(onglet: string): void {
            const o = ["presse", "emojis", "caracteres"].includes(onglet) ? onglet : "presse";
            Etat.fermer();
            Etat.lanceurOuvert = false;
            if (Etat.glyphes === o)
                Etat.glyphes = "";
            else if (Etat.glyphes === "" && fenetre.hyprland)
                fenetre.ouvrirALaSouris(o);
            else
                Etat.glyphes = o;
        }
    }

    // Sous Hyprland, le panneau s'ouvre à la souris, comme Win+V (hyprctl cursorpos).
    // La position du curseur de texte n'est donnée par aucun compositeur Wayland (ni Hyprland ni Niri) : centré sinon.
    readonly property bool hyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""
    // Position de la souris sur cet écran ; (-1, -1) = inconnue
    property point souris: Qt.point(-1, -1)
    property string ongletDemande: ""
    function ouvrirALaSouris(o) {
        ongletDemande = o;
        curseur.running = true;
    }
    Process {
        id: curseur
        command: ["hyprctl", "-j", "cursorpos"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const p = JSON.parse(text);
                    fenetre.souris = Qt.point(p.x - fenetre.screen.x, p.y - fenetre.screen.y);
                } catch (e) {
                    fenetre.souris = Qt.point(-1, -1);
                }
                // Ouvert seulement une fois la position connue : pas de saut du centre vers la souris
                Etat.glyphes = fenetre.ongletDemande;
            }
        }
        // hyprctl absent ou en erreur : centré
        onExited: code => {
            if (code !== 0)
                Etat.glyphes = fenetre.ongletDemande;
        }
    }
    readonly property bool aLaSouris: souris.x >= 0 && souris.y >= 0 && souris.x < width && souris.y < height
    onOuvertChanged: if (!ouvert && !curseur.running) souris = Qt.point(-1, -1)

    function fermer() {
        Etat.glyphes = "";
    }

    // Changement d'onglet ou de catégorie : le contenu arrive en fondu, 8 px du côté où l'on va (Mouvement, CLAUDE.md)
    property real glisse: 0
    property real fondu: 1
    ParallelAnimation {
        id: entree
        NumberAnimation {
            target: fenetre
            property: "glisse"
            to: 0
            duration: Theme.dureeOuvrir
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: fenetre
            property: "fondu"
            from: 0
            to: 1
            duration: Theme.dureeOuvrir
            easing.type: Easing.OutCubic
        }
    }
    function animer(sens) {
        glisse = Theme.decalageMax * sens;
        entree.restart();
    }

    property string ongletPrecedent: ""
    onOngletChanged: {
        const avant = ongletPrecedent;
        ongletPrecedent = onglet;
        if (!ouvert)
            return;
        // À l'ouverture, c'est le panneau qui s'anime ; ensuite, le contenu
        if (avant !== "") {
            const ordre = onglets.map(o => o[0]);
            animer(ordre.indexOf(onglet) > ordre.indexOf(avant) ? 1 : -1);
        }
        champ.text = "";
        champ.forceActiveFocus();
        choix = 0;
        if (onglet === "presse") {
            PressePapiers.actualiser();
        } else {
            Glyphes.charger();
            // Récents s'il y en a, sinon la première catégorie
            if (categorie === 0 && recents.length === 0)
                choisirCategorie(1);
        }
    }

    // ---- Contenu ----
    readonly property string requete: Glyphes.simple(champ.text)
    property int categorieEmojis: 0
    property int categorieCaracteres: 0
    readonly property int categorie: onglet === "caracteres" ? categorieCaracteres : categorieEmojis
    function choisirCategorie(i) {
        if (i !== categorie)
            animer(i > categorie ? 1 : -1);
        if (onglet === "caracteres")
            categorieCaracteres = i;
        else
            categorieEmojis = i;
        choix = 0;
    }
    readonly property var categories: onglet === "caracteres" ? Glyphes.categoriesCaracteres : Glyphes.categoriesEmojis
    readonly property var recents: onglet === "caracteres" ? Glyphes.recentsCaracteres : Glyphes.recentsEmojis

    readonly property var grille: {
        if (!surGrille)
            return [];
        const tout = onglet === "caracteres" ? Glyphes.caracteres : Glyphes.emojis;
        if (requete !== "")
            return tout.filter(x => x.m.includes(requete)).slice(0, 400);
        if (categorie === 0)
            return recents;
        return tout.filter(x => x.g === categorie - 1);
    }

    // Épinglés d'abord, puis l'historique ; la recherche filtre les deux
    readonly property var elements: {
        if (onglet !== "presse")
            return [];
        const q = champ.text.trim().toLowerCase();
        return PressePapiers.epingles.concat(PressePapiers.historique).filter(e => q === "" || (!e.image && e.apercu.toLowerCase().includes(q)));
    }

    readonly property int nombre: surGrille ? grille.length : elements.length
    readonly property var actif: surGrille ? grille[choix] : elements[choix]
    property int choix: 0
    onRequeteChanged: choix = 0

    readonly property int colonnes: 8

    function deplacer(pas) {
        choix = Math.max(0, Math.min(choix + pas, nombre - 1));
    }
    function activer(x) {
        if (!x)
            return;
        if (surGrille)
            Glyphes.inserer(x);
        else
            PressePapiers.coller(x);
    }
    function changerOnglet(pas) {
        const i = onglets.findIndex(o => o[0] === onglet);
        Etat.glyphes = onglets[(i + pas + onglets.length) % onglets.length][0];
    }

    // ---- Interface ----
    MouseArea {
        anchors.fill: parent
        onClicked: fenetre.fermer()
    }

    Panneau {
        id: panneau
        ouvert: fenetre.ouvert
        // À la souris : coin haut gauche 8 px après le pointeur, au-dessus s'il n'y a pas la place, toujours dans l'écran
        origine: fenetre.aLaSouris ? Item.TopLeft : Item.Center
        x: !fenetre.aLaSouris ? Math.round((parent.width - width) / 2) : Math.max(Theme.espace.s, Math.min(fenetre.souris.x + Theme.espace.s, parent.width - width - Theme.espace.s))
        y: !fenetre.aLaSouris ? Math.round(parent.height * 0.2) : Math.max(Theme.espace.s, fenetre.souris.y + Theme.espace.s + height <= parent.height - Theme.espace.s ? fenetre.souris.y + Theme.espace.s : fenetre.souris.y - Theme.espace.s - height)

        Item {
            width: 400
            height: 520

            Column {
                id: haut
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 8

                // Onglets segmentés, comme ceux de la pastille ouverte
                Rectangle {
                    width: parent.width
                    height: 36
                    radius: height / 2
                    color: Theme.inactif
                    Row {
                        anchors.fill: parent
                        anchors.margins: 3
                        Repeater {
                            model: fenetre.onglets
                            Bouton {
                                required property var modelData
                                readonly property bool choisi: fenetre.onglet === modelData[0]
                                width: parent.width / 3
                                height: parent.height
                                fond: choisi ? (Theme.shellClair ? "#FFFFFF" : Theme.zoneOuverte) : "transparent"
                                Accessible.role: Accessible.PageTab
                                Accessible.name: modelData[1]
                                onClicked: Etat.glyphes = modelData[0]
                                contentItem: Texte {
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData[1]
                                    font.weight: Theme.poidsFort
                                    color: choisi ? Theme.texte : Theme.texteSecondaire
                                }
                            }
                        }
                    }
                }

                // Champ de recherche en pilule
                Rectangle {
                    width: parent.width
                    height: 36
                    radius: height / 2
                    color: Theme.inactif
                    Icone {
                        id: loupe
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        nom: "chercher"
                        couleur: Theme.texteSecondaire
                    }
                    T.TextField {
                        id: champ
                        anchors.left: loupe.right
                        anchors.leftMargin: 8
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        height: 32
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.texte
                        placeholderText: ({ presse: "Rechercher dans le presse-papiers", emojis: "Rechercher un émoji", caracteres: "Rechercher un caractère (nom ou U+…)" })[fenetre.onglet] ?? ""
                        placeholderTextColor: Theme.texteDiscret
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.surAccent
                        font.family: Theme.police
                        font.pixelSize: Theme.taille.courant

                        Keys.onEscapePressed: fenetre.fermer()
                        Keys.onReturnPressed: fenetre.activer(fenetre.actif)
                        Keys.onEnterPressed: fenetre.activer(fenetre.actif)
                        Keys.onUpPressed: fenetre.deplacer(fenetre.surGrille ? -fenetre.colonnes : -1)
                        Keys.onDownPressed: fenetre.deplacer(fenetre.surGrille ? fenetre.colonnes : 1)
                        Keys.onPressed: evenement => {
                            const ctrl = evenement.modifiers & Qt.ControlModifier;
                            const k = evenement.key;
                            if (ctrl && (k === Qt.Key_Tab || k === Qt.Key_Backtab))
                                fenetre.changerOnglet(k === Qt.Key_Tab ? 1 : -1);
                            else if (fenetre.surGrille && (k === Qt.Key_Tab || k === Qt.Key_Backtab))
                                fenetre.choisirCategorie((fenetre.categorie + (k === Qt.Key_Tab ? 1 : fenetre.categories.length - 1)) % fenetre.categories.length);
                            else if (fenetre.surGrille && (k === Qt.Key_Left || k === Qt.Key_Right))
                                fenetre.deplacer(k === Qt.Key_Left ? -1 : 1);
                            else if (ctrl && k === Qt.Key_C && champ.selectedText === "" && fenetre.actif)
                                fenetre.surGrille ? Glyphes.copier(fenetre.actif) : PressePapiers.copier(fenetre.actif);
                            else if (!fenetre.surGrille && k === Qt.Key_Delete && fenetre.actif)
                                PressePapiers.supprimer(fenetre.actif);
                            else if (!fenetre.surGrille && ctrl && k === Qt.Key_P && fenetre.actif)
                                fenetre.actif.fichier ? PressePapiers.desepingler(fenetre.actif) : PressePapiers.epingler(fenetre.actif);
                            else
                                return;
                            evenement.accepted = true;
                        }

                        // Les gabarits (Templates) ne dessinent pas le texte indicatif
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: champ.text === "" && champ.preeditText === ""
                            text: champ.placeholderText
                            color: champ.placeholderTextColor
                            font: champ.font
                            elide: Text.ElideRight
                        }
                    }
                }

                // Catégories (émojis et caractères) ; le dernier bouton des émojis change le ton de peau
                Row {
                    visible: fenetre.surGrille
                    width: parent.width
                    height: visible ? 32 : 0
                    Repeater {
                        model: fenetre.categories
                        Bouton {
                            required property var modelData
                            required property int index
                            readonly property bool choisi: fenetre.requete === "" && fenetre.categorie === index
                            width: parent.width / 11
                            height: 32
                            fond: choisi ? Theme.zoneOuverte : "transparent"
                            Accessible.name: modelData[1]
                            onClicked: {
                                champ.text = "";
                                fenetre.choisirCategorie(index);
                                champ.forceActiveFocus();
                            }
                            contentItem: Texte {
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData[0]
                                font.family: fenetre.onglet === "emojis" ? "Noto Color Emoji" : Theme.police
                                font.pixelSize: 17
                                color: choisi ? Theme.texte : Theme.texteSecondaire
                            }
                        }
                    }
                    Bouton {
                        visible: fenetre.onglet === "emojis"
                        width: parent.width / 11
                        height: 32
                        Accessible.name: "Ton de peau"
                        onClicked: {
                            Glyphes.changerTon();
                            champ.forceActiveFocus();
                        }
                        contentItem: Texte {
                            horizontalAlignment: Text.AlignHCenter
                            text: Glyphes.mainsTons[Glyphes.ton]
                            font.family: "Noto Color Emoji"
                            font.pixelSize: 17
                        }
                    }
                }
            }

            // ---- Grille (émojis, caractères) ----
            GridView {
                id: vueGrille
                opacity: fenetre.fondu
                visible: fenetre.surGrille
                x: 12 + fenetre.glisse
                y: haut.y + haut.height + 8
                width: parent.width - 24
                height: pied.y - y - 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor((width - 10) / fenetre.colonnes)
                cellHeight: cellWidth
                model: fenetre.grille
                currentIndex: fenetre.choix
                highlightMoveDuration: 0
                T.ScrollBar.vertical: BarreDefilement {}
                delegate: MouseArea {
                    id: cellule
                    required property var modelData
                    required property int index
                    readonly property bool actifIci: index === fenetre.choix
                    width: vueGrille.cellWidth
                    height: vueGrille.cellHeight
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) fenetre.choix = index
                    onClicked: fenetre.activer(modelData)
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.n
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: Theme.interieur(Theme.arrondi.panneau, 12)
                        color: cellule.actifIci ? Theme.accent : "transparent"
                    }
                    Text {
                        anchors.centerIn: parent
                        text: Glyphes.glyphe(cellule.modelData)
                        font.family: fenetre.onglet === "emojis" ? "Noto Color Emoji" : Theme.police
                        font.pixelSize: fenetre.onglet === "emojis" ? 26 : 22
                        color: cellule.actifIci ? Theme.surAccent : Theme.texte
                    }
                }
                Texte {
                    visible: vueGrille.count === 0
                    width: parent.width
                    height: 80
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: Glyphes.erreur !== "" ? Glyphes.erreur : !Glyphes.charge ? "Chargement…" : fenetre.requete !== "" ? "Aucun résultat" : fenetre.onglet === "emojis" ? "Aucun émoji récent" : "Aucun caractère récent"
                    color: Theme.texteDiscret
                }
            }

            // ---- Presse-papiers ----
            ListView {
                id: vueListe
                opacity: fenetre.fondu
                visible: fenetre.onglet === "presse"
                x: 12 + fenetre.glisse
                y: haut.y + haut.height + 8
                width: parent.width - 24
                height: pied.y - y - 8
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: fenetre.elements
                currentIndex: fenetre.choix
                highlightMoveDuration: 0
                T.ScrollBar.vertical: BarreDefilement {}
                delegate: MouseArea {
                    id: carte
                    required property var modelData
                    required property int index
                    readonly property bool actifIci: index === fenetre.choix
                    readonly property bool epingle: modelData.fichier !== undefined
                    readonly property color avantPlan: actifIci ? Theme.surAccent : Theme.texte
                    width: vueListe.width - 10
                    height: Math.max(48, (modelData.image ? image.height : texte.implicitHeight) + 24)
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) fenetre.choix = index
                    onClicked: PressePapiers.coller(modelData)

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.interieur(Theme.arrondi.panneau, 12)
                        color: carte.actifIci ? Theme.accent : Theme.carte
                    }
                    Texte {
                        id: texte
                        visible: !carte.modelData.image
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 14 - actions.width - 8
                        text: carte.modelData.apercu
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        color: carte.avantPlan
                    }
                    Image {
                        id: image
                        visible: carte.modelData.image
                        x: 12
                        y: 12
                        width: Math.min(implicitWidth, parent.width - 24 - actions.width)
                        height: carte.modelData.image ? Math.min(implicitHeight || 64, 120) : 0
                        fillMode: Image.PreserveAspectFit
                        horizontalAlignment: Image.AlignLeft
                        source: carte.modelData.image && PressePapiers.miniature(carte.modelData) ? "file://" + PressePapiers.miniature(carte.modelData) : ""
                        sourceSize.height: 240
                        asynchronous: true
                        cache: false
                    }

                    // Épingler / supprimer : au survol ou sur la carte active ; l'épingle reste visible une fois mise
                    Row {
                        id: actions
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.top: parent.top
                        anchors.topMargin: 6
                        Repeater {
                            model: [["view-pin", carte.epingle ? "Désépingler" : "Épingler", carte.epingle], ["user-trash", "Supprimer", false]]
                            Bouton {
                                required property var modelData
                                width: 32
                                height: 32
                                opacity: carte.containsMouse || carte.actifIci || modelData[2] ? 1 : 0
                                Accessible.name: modelData[1]
                                onClicked: {
                                    if (modelData[0] === "user-trash")
                                        PressePapiers.supprimer(carte.modelData);
                                    else if (carte.epingle)
                                        PressePapiers.desepingler(carte.modelData);
                                    else
                                        PressePapiers.epingler(carte.modelData);
                                }
                                contentItem: Item {
                                    Icone {
                                        anchors.centerIn: parent
                                        nom: modelData[0]
                                        couleur: modelData[2] && !carte.actifIci ? Theme.accent : carte.avantPlan
                                    }
                                }
                            }
                        }
                    }
                }
                Column {
                    visible: vueListe.count === 0
                    width: parent.width
                    topPadding: 48
                    spacing: 4
                    Texte {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: champ.text !== "" ? "Aucun résultat" : "Rien n'a encore été copié"
                        font.pixelSize: Theme.taille.libelle
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        visible: champ.text === ""
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "Les éléments copiés apparaîtront ici."
                        color: Theme.texteSecondaire
                    }
                }
            }

            // ---- Pied : glyphe actif et son nom, ou l'aide clavier ; « Tout effacer » ----
            Item {
                id: pied
                anchors.bottom: parent.bottom
                width: parent.width
                height: 41
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.separateur
                }
                Row {
                    visible: fenetre.surGrille && fenetre.actif !== undefined
                    x: 20
                    width: parent.width - 40
                    height: 40
                    y: 1
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: fenetre.actif ? Glyphes.glyphe(fenetre.actif) : ""
                        font.family: fenetre.onglet === "emojis" ? "Noto Color Emoji" : Theme.police
                        font.pixelSize: 20
                        color: Theme.texte
                    }
                    Texte {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - aideGrille.width - 10
                        text: fenetre.actif?.n ?? ""
                        color: Theme.texteSecondaire
                    }
                    Texte {
                        id: aideGrille
                        anchors.verticalCenter: parent.verticalCenter
                        text: "↵ Insérer · Ctrl+C Copier"
                        font.pixelSize: Theme.taille.secondaire
                        color: Theme.texteSecondaire
                    }
                }
                Row {
                    visible: fenetre.onglet === "presse"
                    x: 20
                    y: 1
                    height: 40
                    spacing: 14
                    Repeater {
                        model: [["↵", "Coller"], ["Ctrl+P", "Épingler"], ["Suppr", "Supprimer"]]
                        Row {
                            required property var modelData
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Texte {
                                text: modelData[0]
                                font.pixelSize: Theme.taille.secondaire
                                font.weight: Theme.poidsFort
                            }
                            Texte {
                                text: modelData[1]
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }
                }
                Bouton {
                    visible: fenetre.onglet === "presse" && PressePapiers.historique.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1
                    height: 28
                    leftPadding: 12
                    rightPadding: 12
                    fond: Theme.bouton
                    fondSurvol: Theme.survol
                    onClicked: PressePapiers.vider()
                    contentItem: Texte {
                        text: "Tout effacer"
                        font.pixelSize: Theme.taille.secondaire
                        font.weight: Theme.poidsFort
                    }
                }
            }
        }
    }
}
