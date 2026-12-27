import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.services
import qs.composants
import qs.modules.lanceur

// Sélecteur de tâches (Alt+Tab), comme celui de GNOME : une case par appli, la dernière utilisée d'abord,
// et les fenêtres de l'appli choisie dessous quand elle en a plusieurs (Alt + la touche au-dessus de Tab).
// Alt relâché : on y va. Les touches viennent des raccourcis globaux de Hyprland (hyprland/demarrage.lua) :
// ils arrivent dans l'ordre et sans lancer « qs ipc », un Alt+Tab très court n'est donc jamais perdu.
PanelWindow {
    id: fenetre

    property bool ouvert: false
    // [{ id, entree, fenetres }], figées à l'ouverture
    property var applis: []
    property int choix: 0
    property int rang: 0
    readonly property var fenetres: applis[choix]?.fenetres ?? []

    // Fenêtres, de la dernière active à la plus ancienne
    property var recentes: []
    readonly property var active: ToplevelManager.activeToplevel
    onActiveChanged: if (active) recentes = [active].concat(recentes.filter(t => t && t !== active))

    screen: Etat.ecranActif
    // Fermé d'un coup, sans fondu : la surface doit avoir rendu le clavier avant Compositeur.activer(),
    // sinon Hyprland revient à la fenêtre d'avant
    visible: ouvert
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-fedora-hyprland-alttab"
    // Dès l'ouverture : l'appli d'avant ne reçoit pas le relâchement d'Alt (il ouvre le menu de certaines)
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function age(t) {
        const i = recentes.indexOf(t);
        return i < 0 ? recentes.length + Compositeur.rangAvant(t) : i;
    }
    function lister() {
        return Dock.applis.filter(a => a.fenetres.length).map(a => ({
            id: a.id,
            entree: a.entree ?? { icon: a.id, name: a.id },
            fenetres: a.fenetres.slice().sort((x, y) => age(x) - age(y))
        })).sort((x, y) => age(x.fenetres[0]) - age(y.fenetres[0]));
    }
    // Vrai si le sélecteur vient de s'ouvrir, sur l'appli active si elle existe
    function ouvrir() {
        if (ouvert || Etat.captureOuverte || Etat.extinction !== "")
            return false;
        applis = lister();
        if (!applis.length)
            return false;
        Etat.fermer();
        Etat.lanceurOuvert = false;
        Etat.glyphes = "";
        choix = 0;
        rang = 0;
        souris = null;
        ouvert = true;
        return true;
    }
    function changerAppli(sens) {
        // Sans fenêtre active (espace vide), la première est déjà une autre appli
        if (ouvrir() && sens > 0 && !fenetres[0].activated || !ouvert)
            return;
        choix = (choix + sens + applis.length) % applis.length;
        rang = 0;
    }
    function changerFenetre(sens) {
        if (ouvrir() && sens > 0 && !fenetres[0].activated || !ouvert)
            return;
        rang = (rang + sens + fenetres.length) % fenetres.length;
    }
    function valider() {
        if (!ouvert)
            return;
        const f = fenetres[rang];
        ouvert = false;
        if (f)
            Compositeur.activer(f);
    }

    // Une fenêtre fermée pendant le choix
    Connections {
        target: ToplevelManager.toplevels
        function onValuesChanged() {
            const vivantes = ToplevelManager.toplevels.values;
            fenetre.recentes = fenetre.recentes.filter(t => vivantes.includes(t));
            if (!fenetre.ouvert || fenetre.applis.every(a => a.fenetres.every(t => vivantes.includes(t))))
                return;
            const id = fenetre.applis[fenetre.choix]?.id;
            const reste = fenetre.applis.map(a => Object.assign({}, a, { fenetres: a.fenetres.filter(t => vivantes.includes(t)) })).filter(a => a.fenetres.length);
            fenetre.applis = reste;
            fenetre.choix = Math.max(0, reste.findIndex(a => a.id === id));
            fenetre.rang = 0;
            if (!reste.length)
                fenetre.ouvert = false;
        }
    }

    component Raccourci: GlobalShortcut {
        appid: "shell-fedora-hyprland"
    }
    Raccourci {
        name: "appli-suivante"
        description: "Appli suivante (Alt+Tab)"
        onPressed: fenetre.changerAppli(1)
    }
    Raccourci {
        name: "appli-precedente"
        description: "Appli précédente"
        onPressed: fenetre.changerAppli(-1)
    }
    Raccourci {
        name: "fenetre-suivante"
        description: "Fenêtre suivante de l'appli"
        onPressed: fenetre.changerFenetre(1)
    }
    Raccourci {
        name: "fenetre-precedente"
        description: "Fenêtre précédente de l'appli"
        onPressed: fenetre.changerFenetre(-1)
    }
    // Raccourci « au relâchement » : Hyprland n'envoie que released
    Raccourci {
        name: "alt-relache"
        description: "Alt relâché : valide le choix"
        onReleased: fenetre.valider()
    }

    // La souris ne choisit que si elle bouge vraiment (pas à l'ouverture)
    property var souris: null
    function aBouge(item, sx, sy) {
        const p = item.mapToItem(null, sx, sy);
        const oui = souris && Math.abs(p.x - souris.x) + Math.abs(p.y - souris.y) > 1;
        souris = p;
        return oui;
    }

    MouseArea {
        anchors.fill: parent
        focus: true
        acceptedButtons: Qt.AllButtons
        onClicked: fenetre.ouvert = false

        Keys.onEscapePressed: fenetre.ouvert = false
        Keys.onLeftPressed: fenetre.changerAppli(-1)
        Keys.onRightPressed: fenetre.changerAppli(1)
        Keys.onUpPressed: fenetre.changerFenetre(-1)
        Keys.onDownPressed: fenetre.changerFenetre(1)
        Keys.onReturnPressed: fenetre.valider()
        // Secours si le raccourci « alt-relache » manque (touche Alt déplacée dans la disposition)
        Keys.onReleased: e => {
            if (e.key === Qt.Key_Alt)
                fenetre.valider();
        }

        Panneau {
            id: panneau
            readonly property int marge: 12
            readonly property int hauteurCase: 64 + 46
            // Montré après 150 ms, comme GNOME : un Alt+Tab court change de fenêtre sans rien afficher
            ouvert: fenetre.ouvert && !attente.running
            anchors.horizontalCenter: parent.horizontalCenter
            // Centré sur la rangée d'applis : elle ne bouge pas quand la liste des fenêtres s'ouvre dessous
            y: Math.round((parent.height - hauteurCase) / 2) - marge

            Timer {
                id: attente
                interval: Theme.delaiAltTab
                running: fenetre.ouvert
            }

            Item {
                width: rangee.width + 2 * panneau.marge
                height: 2 * panneau.marge + panneau.hauteurCase + (titres.count ? titres.height + Theme.espace.s : 0)
                Behavior on height {
                    enabled: panneau.opacity === 1
                    Anim {}
                }

                ListView {
                    id: rangee
                    readonly property int pas: 112
                    x: panneau.marge
                    y: panneau.marge
                    width: Math.min(count * pas, Math.floor((fenetre.width - 96) / pas) * pas)
                    height: panneau.hauteurCase
                    orientation: ListView.Horizontal
                    interactive: false
                    clip: true
                    model: fenetre.applis
                    currentIndex: fenetre.choix
                    highlightMoveDuration: Theme.dureeOuvrir
                    delegate: CaseAppli {
                        id: kase
                        required property var modelData
                        required property int index
                        width: rangee.pas
                        tailleIcone: 64
                        entree: modelData.entree
                        actif: index === fenetre.choix
                        onSurvole: (sx, sy) => {
                            if (fenetre.aBouge(kase, sx, sy) && !actif) {
                                fenetre.choix = index;
                                fenetre.rang = 0;
                            }
                        }
                        onClicked: {
                            if (!actif) {
                                fenetre.choix = index;
                                fenetre.rang = 0;
                            }
                            fenetre.valider();
                        }
                    }
                }

                // Fenêtres de l'appli choisie, seulement s'il y en a plusieurs
                ListView {
                    id: titres
                    x: panneau.marge + (rangee.width - width) / 2
                    y: rangee.y + rangee.height + Theme.espace.s
                    width: Math.min(rangee.width, 480)
                    height: Math.min(count, 8) * 36
                    clip: true
                    interactive: false
                    model: fenetre.fenetres.length > 1 ? fenetre.fenetres : []
                    currentIndex: fenetre.rang
                    highlightMoveDuration: 0
                    delegate: MouseArea {
                        id: ligne
                        required property var modelData
                        required property int index
                        readonly property bool actif: index === fenetre.rang
                        width: titres.width
                        height: 36
                        hoverEnabled: true
                        onPositionChanged: s => {
                            if (fenetre.aBouge(ligne, s.x, s.y))
                                fenetre.rang = index;
                        }
                        onClicked: {
                            fenetre.rang = index;
                            fenetre.valider();
                        }
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData?.title ?? ""
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.interieur(Theme.arrondi.panneau, panneau.marge)
                            color: ligne.actif ? Theme.accent : "transparent"
                        }
                        Texte {
                            x: 12
                            width: parent.width - 24
                            anchors.verticalCenter: parent.verticalCenter
                            text: ligne.modelData?.title || (fenetre.applis[fenetre.choix]?.entree.name ?? "")
                            color: ligne.actif ? Theme.surAccent : Theme.texte
                        }
                    }
                }
            }
        }
    }
}
