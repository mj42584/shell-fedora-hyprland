import QtQuick
import QtQuick.Templates as T
import Quickshell
import qs
import qs.services
import qs.composants

// Page « Mises à jour » des paramètres (planche « L'assistant de mise à jour ») : blocage dans dnf, mode, briques, alertes,
// points de retour ; puis le déroulé et le résultat.
Item {
    id: page
    // Échap : d'abord la confirmation, puis la fenêtre
    Keys.onEscapePressed: event => {
        event.accepted = demande;
        demande = false;
    }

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
        onTriggered: page.maintenant = Date.now()
    }

    readonly property string verifie: {
        if (Maj.verification)
            return Langue.tr("Vérification…");
        const t = Maj.etat.verifie;
        if (!t)
            return Langue.tr("Jamais vérifié");
        const min = Math.floor((maintenant / 1000 - t) / 60);
        return min < 1 ? Langue.tr("Vérifié à l’instant") : min < 60 ? Langue.tr("Vérifié il y a %1 min", min) : min < 1440 ? Langue.tr("Vérifié il y a %1 h", Math.floor(min / 60)) : Langue.tr("Vérifié le %1", Langue.date(new Date(t * 1000), Langue.tr("d MMMM")));
    }

    readonly property bool testsOk: course?.tests?.every(t => t.ok) ?? true
    readonly property int installees: course?.etapes?.filter(e => e.etat === "fait" && !["point", "tests", "retour"].includes(e.id)).length ?? 0
    readonly property bool retiree: course?.etapes?.some(e => e.etat === "retire") ?? false
    readonly property bool ratee: course?.etapes?.some(e => e.etat === "echec") ?? false
    // Rien à défaire si rien n'a été installé
    readonly property bool peutRevenir: resultat && !course.retour && (course.etapes.some(e => !["point", "tests"].includes(e.id) && (e.etat === "fait" || (course.forcer && e.etat === "echec")))) && (Maj.etat.points?.length ?? 0) > 0

    readonly property string titreEtat: {
        if (enCours)
            return course.retour ? Langue.tr("Retour en arrière") : Langue.tr("Mise à jour en cours");
        if (resultat) {
            if (course.erreur)
                return Langue.tr("Mise à jour arrêtée");
            if (course.retour)
                return ratee ? Langue.tr("Le retour a échoué") : Langue.tr("Versions d’avant remises");
            if (!testsOk)
                return Langue.tr("Un test échoue");
            if (retiree)
                return Langue.tr("Le shell marche, une brique a été remise comme avant");
            return installees === 0 ? Langue.tr("Rien n’a été installé") : ratee ? Langue.tr("Mis à jour en partie, le shell marche") : Langue.tr("Mis à jour, le shell marche");
        }
        return Maj.dispo.length > 1 ? Langue.tr("%1 mises à jour pour ton shell", Maj.dispo.length) : Maj.dispo.length === 1 ? Langue.tr("Une mise à jour pour ton shell") : Maj.etat.verifie ? Langue.tr("Ton shell est à jour") : Langue.tr("Mises à jour du shell");
    }
    readonly property string sousTitreEtat: {
        if (enCours)
            return Langue.tr("La pastille disparaît quelques secondes quand le shell redémarre. L’assistant continue sans elle.");
        if (resultat) {
            if (course.erreur)
                return course.erreur;
            if (!testsOk && !course.retour)
                return Langue.tr("Reviens en arrière, ou garde tout et corrige le shell toi-même.");
            return installees > 1 ? Langue.tr("%1 briques à jour. Tu peux encore revenir en arrière.", installees) : installees === 1 ? Langue.tr("1 brique à jour. Tu peux encore revenir en arrière.") : "";
        }
        return [Maj.resume(Maj.dispo), Maj.etat.erreur, verifie].filter(x => x).map(x => x[0].toUpperCase() + x.slice(1)).join(". ") + ".";
    }

    Item {
        anchors.fill: parent

        // ---- En-tête ----
        Item {
            id: entete
            width: parent.width
            height: 64
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 32
                anchors.right: boutonsEntete.left
                anchors.rightMargin: Theme.espace.l
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Texte {
                    width: parent.width
                    text: page.titreEtat
                    font.pixelSize: Theme.taille.dialogue
                    font.weight: Theme.poidsFort
                }
                Texte {
                    width: parent.width
                    text: page.sousTitreEtat
                    color: Theme.texteSecondaire
                }
            }
            Row {
                id: boutonsEntete
                anchors.right: parent.right
                anchors.rightMargin: 32
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espace.s
                BoutonPilule {
                    visible: page.accueil
                    enabled: !Maj.verification
                    texte: Langue.tr("Vérifier maintenant")
                    onClicked: Maj.verifier()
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
                    visible: page.accueil
                    LigneBloc {
                        premiere: true
                        gras: true
                        titre: Langue.tr("Bloquer les briques du shell dans dnf")
                        sousTitre: Maj.etat.bloque ? Langue.tr("« sudo dnf upgrade » ne touche plus à Hyprland, Quickshell, matugen et Papirus. L’assistant peut toujours les mettre à jour.")
                            : Langue.tr("« sudo dnf upgrade » peut mettre à jour Hyprland, Quickshell, matugen et Papirus sans prévenir.")
                        gauche: Icone {
                            nom: Maj.etat.bloque ? "cadenas" : "cadenas-ouvert"
                        }
                        Interrupteur {
                            id: blocage
                            enabled: !Maj.blocage
                            opacity: enabled ? 1 : 0.5
                            checked: Maj.etat.bloque ?? false
                            Accessible.name: Langue.tr("Bloquer les briques du shell dans dnf")
                            // Le clic casse la liaison : on la remet, l'interrupteur ne suit que ce que dnf a vraiment fait
                            onToggled: {
                                Maj.bloquer(checked);
                                checked = Qt.binding(() => Maj.etat.bloque ?? false);
                            }
                        }
                    }
                }

                Row {
                    visible: page.accueil && Maj.dispo.length > 0
                    width: parent.width
                    spacing: Theme.espace.m
                    Repeater {
                        model: [
                            { id: "sur", nom: Langue.tr("Sûr"), dit: Langue.tr("Seulement ce qui a été testé avec ton shell.") },
                            { id: "assiste", nom: Langue.tr("Assisté"), dit: Langue.tr("Aussi le reste, brique par brique. Ce qui échoue aux tests est retiré tout seul.") },
                            { id: "tout", nom: Langue.tr("Tout forcer"), dit: Langue.tr("Tout installer, même ce qui casse le shell. Rien n’est retiré sans toi.") }
                        ]
                        Bouton {
                            id: carte
                            required property var modelData
                            readonly property bool coche: page.mode === modelData.id
                            width: (parent.width - 2 * Theme.espace.m) / 3
                            height: 96
                            arrondi: Theme.interieur(Theme.arrondi.panneau, Theme.espace.s)
                            fond: Theme.carte
                            padding: 14
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.nom + ". " + modelData.dit
                            Accessible.checked: coche
                            onClicked: page.choisirMode(modelData.id)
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
                    visible: page.accueil && Maj.dispo.length > 0
                    Repeater {
                        model: page.accueil ? Maj.dispo : []
                        Bouton {
                            id: brique
                            required property var modelData
                            required property int index
                            readonly property bool coche: page.coches.includes(modelData.id)
                            readonly property color teinte: modelData.avis === "teste" ? Theme.texte : modelData.avis === "inconnu" ? Theme.temoin : Theme.erreur
                            width: parent.width
                            arrondi: Theme.interieur(Theme.arrondi.panneau, Theme.espace.s)
                            Accessible.role: Accessible.CheckBox
                            Accessible.name: modelData.nom + " " + modelData.dispo + ", " + avis.text
                            Accessible.checked: coche
                            onClicked: page.cocher(modelData.id)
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
                                    text: ({ teste: Langue.tr("Testé"), inconnu: Langue.tr("Pas encore testé"), casse: Langue.tr("Casse le shell") })[brique.modelData.avis]
                                    font.pixelSize: Theme.taille.secondaire
                                    font.weight: Theme.poidsFort
                                    color: brique.teinte
                                }
                            }
                        }
                    }
                }

                Bloc {
                    visible: page.accueil
                    LigneBloc {
                        premiere: true
                        visible: Maj.etat.recompiler ?? false
                        height: visible ? implicitHeight : 0
                        gras: true
                        titre: Langue.tr("Vue d’ensemble à recompiler")
                        sousTitre: Langue.tr("Hyprland a changé de version. Super+O et le coin actif ne marchent plus sans ça.")
                        BoutonPilule {
                            texte: Langue.tr("Recompiler…")
                            onClicked: Maj.recompilerVue()
                        }
                    }
                    Repeater {
                        model: page.accueil ? Maj.briques.filter(b => !b.dispo) : []
                        LigneBloc {
                            required property var modelData
                            required property int index
                            premiere: index === 0 && !(Maj.etat.recompiler ?? false)
                            height: 40
                            titre: modelData.nom
                            precision: modelData.installe
                            Texte {
                                text: Langue.tr("À jour")
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }
                    LigneBloc {
                        premiere: Maj.dispo.length === Maj.briques.length && !(Maj.etat.recompiler ?? false)
                        titre: Langue.tr("Les autres briques suivent Fedora")
                        sousTitre: Langue.tr("Qt, cliphist, grim, wf-recorder, tesseract, PipeWire, NetworkManager… : le shell ne fait que les utiliser.")
                    }
                }

                Column {
                    visible: page.accueil
                    width: parent.width
                    spacing: 10
                    Texte {
                        text: Langue.tr("Alertes")
                        font.weight: Theme.poidsFort
                    }
                    Bloc {
                        LigneBloc {
                            premiere: true
                            titre: Langue.tr("Chercher les mises à jour")
                            Segments {
                                choix: [{ id: "jour", nom: Langue.tr("Chaque jour") }, { id: "semaine", nom: Langue.tr("Chaque semaine") }, { id: "jamais", nom: Langue.tr("Jamais") }]
                                valeur: Config.majVerifier
                                onChoisi: id => Config.majVerifier = id
                            }
                        }
                        LigneBloc {
                            titre: Langue.tr("Me prévenir")
                            Segments {
                                choix: [{ id: "toutes", nom: Langue.tr("Toutes") }, { id: "testees", nom: Langue.tr("Testées seulement") }, { id: "jamais", nom: Langue.tr("Jamais") }]
                                valeur: Config.majAlerte
                                onChoisi: id => Config.majAlerte = id
                            }
                        }
                    }
                }

                Column {
                    visible: page.accueil && (Maj.etat.points?.length ?? 0) > 0
                    width: parent.width
                    spacing: 10
                    Texte {
                        text: Langue.tr("Points de retour")
                        font.weight: Theme.poidsFort
                    }
                    Bloc {
                        Repeater {
                            model: page.accueil ? Maj.etat.points ?? [] : []
                            LigneBloc {
                                required property var modelData
                                required property int index
                                premiere: index === 0
                                titre: Langue.date(new Date(modelData.id * 1000), Langue.tr("d MMMM, hh:mm"))
                                sousTitre: modelData.dit
                                BoutonPilule {
                                    texte: Langue.tr("Revenir")
                                    Accessible.name: Langue.tr("Revenir au %1", parent.parent.titre)
                                    onClicked: Maj.revenir(modelData.id)
                                }
                            }
                        }
                    }
                }

                // ==== En cours, puis résultat ====
                Rectangle {
                    visible: page.enCours
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.piste
                    Rectangle {
                        readonly property var e: page.course?.etapes ?? []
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
                    visible: !page.accueil
                    Repeater {
                        // Résultat : seulement les briques
                        model: (page.course?.etapes ?? []).filter(e => page.enCours || !["point", "tests"].includes(e.id))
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
                                text: ({ attente: "", encours: Langue.tr("En cours"), fait: page.enCours || page.course.retour ? Langue.tr("Fait") : Langue.tr("Installé"), retire: Langue.tr("Remis comme avant"), echec: Langue.tr("Échec") })[etape.e]
                                font.pixelSize: Theme.taille.secondaire
                                font.weight: Theme.poidsFort
                                color: etape.souci ? Theme.temoin : Theme.texteSecondaire
                            }
                        }
                    }
                }

                Column {
                    visible: page.resultat && (page.course?.tests?.length ?? 0) > 0
                    width: parent.width
                    spacing: 10
                    Texte {
                        text: Langue.tr("Tests du shell")
                        font.weight: Theme.poidsFort
                    }
                    Bloc {
                        Repeater {
                            model: page.resultat ? page.course.tests : []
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
            readonly property bool montre: !page.accueil || Maj.dispo.length > 0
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
                text: page.enCours ? Langue.tr("N’éteins pas le PC.")
                    : page.resultat ? (page.peutRevenir ? Langue.tr("Les versions d’avant sont gardées de côté.") : "")
                    : page.choix.length === 0 ? Langue.tr("Coche au moins une brique.")
                    : page.mode === "tout" ? Langue.tr("Rien ne sera retiré, même si un test échoue.") : Langue.tr("Un point de retour est créé avant. Ce qui échoue aux tests est retiré.")
            }
            Row {
                id: boutonsPied
                anchors.right: parent.right
                anchors.rightMargin: 32
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.espace.m
                BoutonPilule {
                    visible: page.accueil
                    enabled: page.choix.length > 0 && !Maj.verification
                    principal: true
                    texte: page.mode === "tout" ? Langue.tr("Tout forcer…") : page.choix.length > 1 ? Langue.tr("Installer %1 mises à jour", page.choix.length) : Langue.tr("Installer")
                    onClicked: page.installer()
                }
                // Le bouton conseillé est à l'accent : revenir si un test échoue, sinon terminer
                BoutonPilule {
                    visible: page.peutRevenir
                    principal: !page.testsOk
                    texte: Langue.tr("Revenir en arrière")
                    onClicked: Maj.revenir("")
                }
                BoutonPilule {
                    visible: page.resultat
                    principal: !(page.peutRevenir && !page.testsOk)
                    texte: principal ? Langue.tr("Terminé") : Langue.tr("Garder quand même")
                    onClicked: Maj.terminer()
                }
            }
        }

        // ---- Confirmation de « Tout forcer » ----
        Rectangle {
            anchors.fill: parent
            visible: page.demande
            color: Qt.rgba(0, 0, 0, 0.5)
            onVisibleChanged: if (visible) annuler.forceActiveFocus()
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: page.demande = false
            }
            Panneau {
                anchors.centerIn: parent
                ouvert: page.demande
                Column {
                    width: 420
                    padding: Theme.espace.xl
                    spacing: Theme.espace.m
                    readonly property real utile: width - 2 * padding
                    Texte {
                        text: Langue.tr("Installer malgré le risque ?")
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: parent.utile
                        wrapMode: Text.Wrap
                        lineHeight: 1.2
                        color: Theme.texteSecondaire
                        text: Langue.tr("Le shell peut ne plus marcher : pastille, lanceur ou verrouillage. Un point de retour est créé avant.\n\nSi l’écran reste vide : Ctrl+Alt+F3, puis la commande « shell-maj retour ».")
                    }
                    Row {
                        spacing: Theme.espace.m
                        BoutonDialogue {
                            id: annuler
                            width: (parent.parent.utile - Theme.espace.m) / 2
                            texte: Langue.tr("Annuler")
                            onClicked: page.demande = false
                        }
                        BoutonDialogue {
                            width: (parent.parent.utile - Theme.espace.m) / 2
                            texte: Langue.tr("Installer")
                            principal: true
                            onClicked: page.installer()
                        }
                    }
                }
            }
        }
    }
}
