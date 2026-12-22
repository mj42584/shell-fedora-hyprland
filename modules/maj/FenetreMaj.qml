import QtQuick
import QtQuick.Templates as T
import Quickshell
import qs
import qs.services
import qs.composants

// Fenêtre « Mises à jour » (maquette « L'assistant de mise à jour ») : blocage dans dnf, mode, briques, alertes,
// points de retour ; puis le déroulé et le résultat. Couleurs des panneaux : c'est une fenêtre du shell.
FloatingWindow {
    id: fenetre

    title: "Mises à jour du shell"
    implicitWidth: 756
    implicitHeight: 678
    minimumSize: Qt.size(620, 420)
    color: Theme.panneau
    onClosed: fermer()

    readonly property var course: Maj.course
    readonly property bool enCours: course !== null && !course.fini
    readonly property bool resultat: course !== null && course.fini
    readonly property bool accueil: course === null

    // "sur" (seulement testé), "assiste" (aussi le reste, retiré s'il échoue), "tout" (rien n'est retiré), "" (coché à la main)
    property string mode: "sur"
    property var coches: []
    property bool demande: false
    property real maintenant: Date.now()

    readonly property var choix: Maj.dispo.filter(b => coches.includes(b.id))

    function choisirMode(m) {
        mode = m;
        coches = Maj.dispo.filter(b => m === "tout" || b.avis === "teste" || (m === "assiste" && b.avis === "inconnu")).map(b => b.id);
    }
    function cocher(id) {
        coches = coches.includes(id) ? coches.filter(x => x !== id) : coches.concat(id);
        if (mode !== "tout")
            mode = "";
    }
    function installer() {
        if (mode === "tout" && !demande) {
            demande = true;
            return;
        }
        demande = false;
        Maj.installer(choix.map(b => b.id), mode === "tout");
    }
    function fermer() {
        Maj.terminer();
        Maj.fenetre = false;
    }
    function pluriel(n, mot) {
        return n + " " + mot + (n > 1 ? "s" : "");
    }

    readonly property string cleDispo: Maj.dispo.map(b => b.id + b.dispo + b.avis).join()
    onCleDispoChanged: choisirMode(mode || "sur")
    Component.onCompleted: {
        choisirMode("sur");
        // Jamais vérifié, ou il y a plus d'une heure
        if (accueil && Date.now() / 1000 - (Maj.etat.verifie ?? 0) > 3600)
            Maj.verifier();
    }
    Timer {
        running: true
        repeat: true
        interval: 60000
        onTriggered: fenetre.maintenant = Date.now()
    }

    readonly property string verifie: {
        if (Maj.verification)
            return "Vérification…";
        const t = Maj.etat.verifie;
        if (!t)
            return "Jamais vérifié";
        const min = Math.floor((maintenant / 1000 - t) / 60);
        return min < 1 ? "Vérifié à l’instant" : min < 60 ? "Vérifié il y a " + min + " min" : min < 1440 ? "Vérifié il y a " + Math.floor(min / 60) + " h" : "Vérifié le " + Horloge.fr.toString(new Date(t * 1000), "d MMMM");
    }

    readonly property bool testsOk: course?.tests?.every(t => t.ok) ?? true
    readonly property int installees: course?.etapes?.filter(e => e.etat === "fait" && !["point", "tests", "retour"].includes(e.id)).length ?? 0
    readonly property bool retiree: course?.etapes?.some(e => e.etat === "retire") ?? false
    readonly property bool ratee: course?.etapes?.some(e => e.etat === "echec") ?? false
    // Rien à défaire si rien n'a été installé
    readonly property bool peutRevenir: resultat && !course.retour && (course.etapes.some(e => !["point", "tests"].includes(e.id) && (e.etat === "fait" || (course.forcer && e.etat === "echec")))) && (Maj.etat.points?.length ?? 0) > 0

    readonly property string titreEtat: {
        if (enCours)
            return course.retour ? "Retour en arrière" : "Mise à jour en cours";
        if (resultat) {
            if (course.erreur)
                return "Mise à jour arrêtée";
            if (course.retour)
                return ratee ? "Le retour a échoué" : "Versions d’avant remises";
            if (!testsOk)
                return "Un test échoue";
            if (retiree)
                return "Le shell marche, une brique a été remise comme avant";
            return installees === 0 ? "Rien n’a été installé" : ratee ? "Mis à jour en partie, le shell marche" : "Mis à jour, le shell marche";
        }
        return Maj.dispo.length > 0 ? (Maj.dispo.length > 1 ? Maj.dispo.length + " mises" : "Une mise") + " à jour pour ton shell" : Maj.etat.verifie ? "Ton shell est à jour" : "Mises à jour du shell";
    }
    readonly property string sousTitreEtat: {
        if (enCours)
            return "La pastille disparaît quelques secondes quand le shell redémarre. L’assistant continue sans elle.";
        if (resultat) {
            if (course.erreur)
                return course.erreur;
            if (!testsOk && !course.retour)
                return "Reviens en arrière, ou garde tout et corrige le shell toi-même.";
            return installees > 0 ? pluriel(installees, "brique") + " à jour. Tu peux encore revenir en arrière." : "";
        }
        return [Maj.resume(Maj.dispo), Maj.etat.erreur, verifie].filter(x => x).map(x => x[0].toUpperCase() + x.slice(1)).join(". ") + ".";
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: fenetre.demande ? fenetre.demande = false : fenetre.fermer()

        // ---- En-tête ----
        Item {
            id: entete
            width: parent.width
            height: 72
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 32
                anchors.right: boutonsEntete.left
                anchors.rightMargin: Theme.espace.l
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 4
                spacing: 2
                Texte {
                    width: parent.width
                    text: fenetre.titreEtat
                    font.pixelSize: Theme.taille.dialogue
                    font.weight: Theme.poidsFort
                }
                Texte {
                    width: parent.width
                    text: fenetre.sousTitreEtat
                    color: Theme.texteSecondaire
                }
            }
            Row {
                id: boutonsEntete
                anchors.right: parent.right
                anchors.rightMargin: 32
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 4
                spacing: Theme.espace.s
                BoutonPilule {
                    visible: fenetre.accueil
                    enabled: !Maj.verification
                    texte: "Vérifier maintenant"
                    onClicked: Maj.verifier()
                }
                BoutonRond {
                    width: 34
                    height: 34
                    icone: "fermer"
                    Accessible.name: "Fermer"
                    onClicked: fenetre.fermer()
                }
            }
        }

        // ---- Contenu ----
        Flickable {
            id: defilement
            anchors.top: entete.bottom
            anchors.bottom: pied.top
            width: parent.width
            contentHeight: contenu.height + 32
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            T.ScrollBar.vertical: BarreDefilement {}

            Column {
                id: contenu
                x: 32
                y: Theme.espace.s
                width: parent.width - 64
                spacing: 20

                // ==== Accueil ====
                Bloc {
                    visible: fenetre.accueil
                    LigneBloc {
                        premiere: true
                        gras: true
                        titre: "Bloquer les briques du shell dans dnf"
                        sousTitre: Maj.etat.bloque ? "« sudo dnf upgrade » ne touche plus à Hyprland, Quickshell, matugen et Papirus. L’assistant peut toujours les mettre à jour."
                            : "« sudo dnf upgrade » peut mettre à jour Hyprland, Quickshell, matugen et Papirus sans prévenir."
                        gauche: Icone {
                            nom: Maj.etat.bloque ? "cadenas" : "cadenas-ouvert"
                        }
                        Interrupteur {
                            id: blocage
                            enabled: !Maj.blocage
                            opacity: enabled ? 1 : 0.5
                            checked: Maj.etat.bloque ?? false
                            Accessible.name: "Bloquer les briques du shell dans dnf"
                            // Le clic casse la liaison : on la remet, l'interrupteur ne suit que ce que dnf a vraiment fait
                            onToggled: {
                                Maj.bloquer(checked);
                                checked = Qt.binding(() => Maj.etat.bloque ?? false);
                            }
                        }
                    }
                }

                Row {
                    visible: fenetre.accueil && Maj.dispo.length > 0
                    width: parent.width
                    spacing: Theme.espace.m
                    Repeater {
                        model: [
                            { id: "sur", nom: "Sûr", dit: "Seulement ce qui a été testé avec ton shell." },
                            { id: "assiste", nom: "Assisté", dit: "Aussi le reste, brique par brique. Ce qui échoue aux tests est retiré tout seul." },
                            { id: "tout", nom: "Tout forcer", dit: "Tout installer, même ce qui casse le shell. Rien n’est retiré sans toi." }
                        ]
                        Bouton {
                            id: carte
                            required property var modelData
                            readonly property bool coche: fenetre.mode === modelData.id
                            width: (parent.width - 2 * Theme.espace.m) / 3
                            height: 96
                            arrondi: Theme.interieur(Theme.arrondi.panneau, Theme.espace.s)
                            fond: Theme.carte
                            padding: 14
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.nom + ". " + modelData.dit
                            Accessible.checked: coche
                            onClicked: fenetre.choisirMode(modelData.id)
                            contentItem: Column {
                                spacing: 4
                                Texte {
                                    text: carte.modelData.nom
                                    font.weight: Theme.poidsFort
                                }
                                Texte {
                                    width: parent.width
                                    text: carte.modelData.dit
                                    wrapMode: Text.Wrap
                                    font.pixelSize: Theme.taille.secondaire
                                    color: Theme.texteSecondaire
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                visible: carte.coche
                                radius: carte.arrondi
                                color: "transparent"
                                border.width: 2
                                border.color: Theme.accent
                            }
                        }
                    }
                }

                Bloc {
                    visible: fenetre.accueil && Maj.dispo.length > 0
                    Repeater {
                        model: fenetre.accueil ? Maj.dispo : []
                        Bouton {
                            id: brique
                            required property var modelData
                            required property int index
                            readonly property bool coche: fenetre.coches.includes(modelData.id)
                            readonly property color teinte: modelData.avis === "teste" ? Theme.texte : modelData.avis === "inconnu" ? Theme.temoin : Theme.erreur
                            width: parent.width
                            arrondi: Theme.interieur(Theme.arrondi.panneau, Theme.espace.s)
                            Accessible.role: Accessible.CheckBox
                            Accessible.name: modelData.nom + " " + modelData.dispo + ", " + avis.text
                            Accessible.checked: coche
                            onClicked: fenetre.cocher(modelData.id)
                            contentItem: LigneBloc {
                                premiere: brique.index === 0
                                gras: true
                                titre: brique.modelData.nom
                                precision: brique.modelData.installe + " → " + brique.modelData.dispo
                                sousTitre: brique.modelData.dit
                                gauche: Rectangle {
                                    width: 20
                                    height: 20
                                    radius: 6
                                    color: brique.coche ? Theme.accent : "transparent"
                                    border.width: brique.coche ? 0 : 2
                                    border.color: Theme.texteDiscret
                                    Icone {
                                        visible: brique.coche
                                        anchors.centerIn: parent
                                        nom: "coche"
                                        taille: 12
                                        couleur: Theme.surAccent
                                    }
                                }
                                Icone {
                                    anchors.verticalCenter: parent.verticalCenter
                                    nom: brique.modelData.avis === "teste" ? "coche" : brique.modelData.avis === "inconnu" ? "info" : "alerte"
                                    taille: 14
                                    couleur: brique.teinte
                                }
                                Texte {
                                    id: avis
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: ({ teste: "Testé", inconnu: "Pas encore testé", casse: "Casse le shell" })[brique.modelData.avis]
                                    font.pixelSize: Theme.taille.secondaire
                                    font.weight: Theme.poidsFort
                                    color: brique.teinte
                                }
                            }
                        }
                    }
                }

                Bloc {
                    visible: fenetre.accueil
                    LigneBloc {
                        premiere: true
                        visible: Maj.etat.recompiler ?? false
                        height: visible ? implicitHeight : 0
                        gras: true
                        titre: "Vue d’ensemble à recompiler"
                        sousTitre: "Hyprland a changé de version. Super+O et le coin actif ne marchent plus sans ça."
                        BoutonPilule {
                            texte: "Recompiler…"
                            onClicked: Maj.recompilerVue()
                        }
                    }
                    Repeater {
                        model: fenetre.accueil ? Maj.briques.filter(b => !b.dispo) : []
                        LigneBloc {
                            required property var modelData
                            required property int index
                            premiere: index === 0 && !(Maj.etat.recompiler ?? false)
                            height: 40
                            titre: modelData.nom
                            precision: modelData.installe
                            Texte {
                                text: "À jour"
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }
                    LigneBloc {
                        premiere: Maj.dispo.length === Maj.briques.length && !(Maj.etat.recompiler ?? false)
                        titre: "Les autres briques suivent Fedora"
                        sousTitre: "Qt, cliphist, grim, wf-recorder, tesseract, PipeWire, NetworkManager… : le shell ne fait que les utiliser."
                    }
                }

                Column {
                    visible: fenetre.accueil
                    width: parent.width
                    spacing: 10
                    Texte {
                        text: "Alertes"
                        font.weight: Theme.poidsFort
                    }
                    Bloc {
                        LigneBloc {
                            premiere: true
                            titre: "Chercher les mises à jour"
                            Segments {
                                choix: [{ id: "jour", nom: "Chaque jour" }, { id: "semaine", nom: "Chaque semaine" }, { id: "jamais", nom: "Jamais" }]
                                valeur: Config.majVerifier
                                onChoisi: id => Config.majVerifier = id
                            }
                        }
                        LigneBloc {
                            titre: "Me prévenir"
                            Segments {
                                choix: [{ id: "toutes", nom: "Toutes" }, { id: "testees", nom: "Testées seulement" }, { id: "jamais", nom: "Jamais" }]
                                valeur: Config.majAlerte
                                onChoisi: id => Config.majAlerte = id
                            }
                        }
                    }
                }

                Column {
                    visible: fenetre.accueil && (Maj.etat.points?.length ?? 0) > 0
                    width: parent.width
                    spacing: 10
                    Texte {
                        text: "Points de retour"
                        font.weight: Theme.poidsFort
                    }
                    Bloc {
                        Repeater {
                            model: fenetre.accueil ? Maj.etat.points ?? [] : []
                            LigneBloc {
                                required property var modelData
                                required property int index
                                premiere: index === 0
                                titre: Horloge.fr.toString(new Date(modelData.id * 1000), "d MMMM, hh:mm")
                                sousTitre: modelData.dit
                                BoutonPilule {
                                    texte: "Revenir"
                                    Accessible.name: "Revenir au " + parent.parent.titre
                                    onClicked: Maj.revenir(modelData.id)
                                }
                            }
                        }
                    }
                }

                // ==== En cours, puis résultat ====
                Rectangle {
                    visible: fenetre.enCours
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.piste
                    Rectangle {
                        readonly property var e: fenetre.course?.etapes ?? []
                        height: 6
                        radius: 3
                        color: Theme.accent
                        width: parent.width * e.filter(x => !["attente", "encours"].includes(x.etat)).length / Math.max(1, e.length)
                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.dureeOuvrir
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                Bloc {
                    visible: !fenetre.accueil
                    Repeater {
                        // Résultat : seulement les briques
                        model: (fenetre.course?.etapes ?? []).filter(e => fenetre.enCours || !["point", "tests"].includes(e.id))
                        LigneBloc {
                            id: etape
                            required property var modelData
                            required property int index
                            readonly property string e: modelData.etat
                            readonly property bool souci: e === "echec" || e === "retire"
                            premiere: index === 0
                            gras: true
                            opacity: e === "attente" ? 0.6 : 1
                            titre: modelData.nom
                            sousTitre: modelData.dit
                            gauche: Rectangle {
                                width: 22
                                height: 22
                                radius: 11
                                color: ["attente", "encours"].includes(etape.e) ? "transparent" : Theme.bouton
                                border.width: ["attente", "encours"].includes(etape.e) ? 2 : 0
                                border.color: etape.e === "encours" ? Theme.accent : Theme.piste
                                Icone {
                                    visible: !["attente", "encours"].includes(etape.e)
                                    anchors.centerIn: parent
                                    nom: etape.souci ? "alerte" : "coche"
                                    taille: 14
                                    couleur: etape.souci ? Theme.temoin : Theme.texte
                                }
                            }
                            Texte {
                                text: ({ attente: "", encours: "En cours", fait: fenetre.enCours || fenetre.course.retour ? "Fait" : "Installé", retire: "Remis comme avant", echec: "Échec" })[etape.e]
                                font.pixelSize: Theme.taille.secondaire
                                font.weight: Theme.poidsFort
                                color: etape.souci ? Theme.temoin : Theme.texteSecondaire
                            }
                        }
                    }
                }

                Column {
                    visible: fenetre.resultat && (fenetre.course?.tests?.length ?? 0) > 0
                    width: parent.width
                    spacing: 10
                    Texte {
                        text: "Tests du shell"
                        font.weight: Theme.poidsFort
                    }
                    Bloc {
                        Repeater {
                            model: fenetre.resultat ? fenetre.course.tests : []
                            LigneBloc {
                                required property var modelData
                                required property int index
                                premiere: index === 0
                                height: 40
                                titre: modelData.nom
                                Icone {
                                    nom: modelData.ok ? "coche" : "alerte"
                                    taille: 14
                                    couleur: modelData.ok ? Theme.texte : Theme.temoin
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- Pied ----
        Item {
            id: pied
            readonly property bool montre: !fenetre.accueil || Maj.dispo.length > 0
            anchors.bottom: parent.bottom
            width: parent.width
            height: montre ? 64 : 0
            visible: montre
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.separateur
            }
            Texte {
                anchors.left: parent.left
                anchors.leftMargin: 32
                anchors.right: boutonsPied.left
                anchors.rightMargin: Theme.espace.l
                anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.Wrap
                font.pixelSize: Theme.taille.secondaire
                color: Theme.texteSecondaire
                text: fenetre.enCours ? "N’éteins pas le PC."
                    : fenetre.resultat ? (fenetre.peutRevenir ? "Les versions d’avant sont gardées de côté." : "")
                    : fenetre.choix.length === 0 ? "Coche au moins une brique."
                    : fenetre.mode === "tout" ? "Rien ne sera retiré, même si un test échoue." : "Un point de retour est créé avant. Ce qui échoue aux tests est retiré."
            }
            Row {
                id: boutonsPied
                anchors.right: parent.right
                anchors.rightMargin: 32
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espace.m
                BoutonPilule {
                    visible: fenetre.accueil
                    enabled: fenetre.choix.length > 0 && !Maj.verification
                    principal: true
                    texte: fenetre.mode === "tout" ? "Tout forcer…" : fenetre.choix.length > 1 ? "Installer " + fenetre.choix.length + " mises à jour" : "Installer"
                    onClicked: fenetre.installer()
                }
                // Le bouton conseillé est à l'accent : revenir si un test échoue, sinon terminer
                BoutonPilule {
                    visible: fenetre.peutRevenir
                    principal: !fenetre.testsOk
                    texte: "Revenir en arrière"
                    onClicked: Maj.revenir("")
                }
                BoutonPilule {
                    visible: fenetre.resultat
                    principal: !(fenetre.peutRevenir && !fenetre.testsOk)
                    texte: principal ? "Terminé" : "Garder quand même"
                    onClicked: Maj.terminer()
                }
            }
        }

        // ---- Confirmation de « Tout forcer » ----
        Rectangle {
            anchors.fill: parent
            visible: fenetre.demande
            color: Qt.rgba(0, 0, 0, 0.5)
            onVisibleChanged: if (visible) annuler.forceActiveFocus()
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: fenetre.demande = false
            }
            Panneau {
                anchors.centerIn: parent
                ouvert: fenetre.demande
                Column {
                    width: 420
                    padding: Theme.espace.xl
                    spacing: Theme.espace.m
                    readonly property real utile: width - 2 * padding
                    Texte {
                        text: "Installer malgré le risque ?"
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: parent.utile
                        wrapMode: Text.Wrap
                        lineHeight: 1.2
                        color: Theme.texteSecondaire
                        text: "Le shell peut ne plus marcher : pastille, lanceur ou verrouillage. Un point de retour est créé avant.\n\nSi l’écran reste vide : Ctrl+Alt+F3, puis la commande « shell-maj retour »."
                    }
                    Row {
                        spacing: Theme.espace.m
                        BoutonDialogue {
                            id: annuler
                            width: (parent.parent.utile - Theme.espace.m) / 2
                            texte: "Annuler"
                            onClicked: fenetre.demande = false
                        }
                        BoutonDialogue {
                            width: (parent.parent.utile - Theme.espace.m) / 2
                            texte: "Installer"
                            principal: true
                            onClicked: fenetre.installer()
                        }
                    }
                }
            }
        }
    }
}
