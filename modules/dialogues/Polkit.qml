import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.composants

// Mot de passe administrateur (agent polkit), même base que le verrouillage, dans un dialogue modal :
// « Authentification requise », message de l'appli, avatar + nom, champ, erreur, Détails, Annuler / Authentifier.
// L'agent est un petit script Python (outils/agent-polkit.py) : Quickshell 0.2 n'a pas de module polkit.
Scope {
    id: root

    // Demande en cours : { cookie, message, action, programme, utilisateur, invite, echo, erreur }
    property var demande: null
    property bool attente: false
    property bool details: false
    readonly property bool ouvert: demande !== null

    function envoyer(m) {
        agent.write(JSON.stringify(m) + "\n");
    }
    function authentifier(motDePasse) {
        if (!demande || attente)
            return;
        attente = true;
        envoyer({ type: "reponse", cookie: demande.cookie, motDePasse: motDePasse });
    }
    function annuler() {
        if (demande)
            envoyer({ type: "annuler", cookie: demande.cookie });
        demande = null;
    }

    Process {
        id: agent
        running: true
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("outils/agent-polkit.py")]
        stdout: SplitParser {
            onRead: ligne => {
                let m;
                try {
                    m = JSON.parse(ligne);
                } catch (e) {
                    return;
                }
                if (m.type === "demande") {
                    root.attente = false;
                    if (!root.demande || root.demande.cookie !== m.cookie)
                        root.details = false;
                    root.demande = m;
                } else if (m.type === "erreur" && root.demande?.cookie === m.cookie) {
                    root.demande = Object.assign({}, root.demande, { erreur: m.message });
                } else if (m.type === "fini" && root.demande?.cookie === m.cookie) {
                    root.attente = false;
                    root.demande = null;
                } else if (m.type === "echec" && !root.echecSignale) {
                    root.echecSignale = true; // une seule fois : on réessaie toutes les 30 s
                    console.warn("Agent polkit non enregistré :", m.message);
                }
            }
        }
        stderr: SplitParser {
            onRead: ligne => console.warn("agent polkit :", ligne)
        }
        onExited: code => {
            root.demande = null;
            relance.start();
        }
    }

    // Un autre agent tient la place (mate-polkit…) ou l'agent a planté : on réessaie plus tard
    property bool echecSignale: false

    Timer {
        id: relance
        interval: 30000
        onTriggered: agent.running = true
    }

    Variants {
        model: Quickshell.screens

        FondDialogue {
            required property ShellScreen modelData
            screen: modelData
            ouvert: root.ouvert
            principal: modelData === Etat.ecranActif
            onAnnuler: root.annuler()

            Panneau {
                anchors.centerIn: parent
                ouvert: root.ouvert

                Column {
                    id: colonne
                    width: 400
                    padding: Theme.espace.xl
                    spacing: Theme.espace.m
                    readonly property real largeur: width - 2 * padding

                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        text: "Authentification requise"
                        font.pixelSize: Theme.taille.dialogue
                        font.weight: Theme.poidsFort
                    }
                    Texte {
                        width: colonne.largeur
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.demande?.message ?? ""
                        color: Theme.texteSecondaire
                    }
                    Avatar {
                        anchors.horizontalCenter: parent.horizontalCenter
                        taille: 72
                    }
                    Texte {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.demande?.utilisateur ?? ""
                        font.weight: Theme.poidsFort
                    }
                    ChampMotDePasse {
                        id: champ
                        width: colonne.largeur
                        avecBouton: false
                        occupe: root.attente
                        champ.echoMode: root.demande?.echo ? TextInput.Normal : TextInput.Password
                        champ.placeholderText: {
                            const p = (root.demande?.invite ?? "").replace(/[:\s]+$/, "");
                            return p === "" || /^(password|mot de passe)$/i.test(p) ? "Mot de passe" : p;
                        }
                        onValide: {
                            root.authentifier(texte);
                            texte = "";
                        }
                        Connections {
                            target: root
                            function onDemandeChanged() {
                                if (root.demande)
                                    champ.champ.forceActiveFocus();
                            }
                        }
                    }
                    Texte {
                        width: colonne.largeur
                        visible: text !== ""
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.demande?.erreur ?? ""
                        font.pixelSize: Theme.taille.secondaire
                        font.weight: Theme.poidsFort
                        color: Theme.erreur
                    }

                    // Détails : action et programme
                    Bouton {
                        height: 24
                        leftPadding: 0
                        rightPadding: 8
                        fondSurvol: "transparent"
                        onClicked: root.details = !root.details
                        contentItem: Row {
                            spacing: 6
                            Icone {
                                anchors.verticalCenter: parent.verticalCenter
                                nom: "droite"
                                taille: 12
                                trait: 2.4
                                rotation: root.details ? 90 : 0
                                couleur: Theme.texteSecondaire
                            }
                            Texte {
                                text: "Détails"
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }
                    Column {
                        visible: root.details
                        width: colonne.largeur
                        spacing: 2
                        Repeater {
                            model: [["Action", root.demande?.action ?? ""], ["Programme", root.demande?.programme ?? ""]].filter(d => d[1] !== "")
                            Texte {
                                required property var modelData
                                width: colonne.largeur
                                wrapMode: Text.WrapAnywhere
                                text: modelData[0] + " : " + modelData[1]
                                font.pixelSize: Theme.taille.secondaire
                                color: Theme.texteSecondaire
                            }
                        }
                    }

                    Row {
                        spacing: Theme.espace.m
                        topPadding: Theme.espace.s
                        BoutonDialogue {
                            width: (colonne.largeur - Theme.espace.m) / 2
                            texte: "Annuler"
                            onClicked: root.annuler()
                        }
                        BoutonDialogue {
                            width: (colonne.largeur - Theme.espace.m) / 2
                            texte: "Authentifier"
                            principal: true
                            enabled: !root.attente
                            onClicked: champ.valide()
                        }
                    }
                }
            }
        }
    }
}
