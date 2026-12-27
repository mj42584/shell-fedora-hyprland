import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.composants

// Adresses d'une carte réseau (`carte` : son nom), chacune avec un bouton pour la copier. Relues tant qu'elles sont affichées.
Column {
    id: root
    property string carte
    // [{ nom, valeur }]
    property var lignes: []
    property string copiee: ""

    width: parent.width
    bottomPadding: Theme.espace.s

    function lire(texte) {
        const v = { "IP4.ADDRESS": [], "IP4.GATEWAY": [], "IP4.DNS": [], "IP6.ADDRESS": [], "IP6.DNS": [], "GENERAL.HWADDR": [] };
        for (const l of texte.split("\n")) {
            const i = l.indexOf(":");
            const valeur = l.slice(i + 1).replace(/\/\d+$/, "");
            // Adresses fe80 : elles ne servent qu'à la carte elle-même
            if (i > 0 && valeur !== "" && !valeur.startsWith("fe80:"))
                v[l.slice(0, i).replace(/\[\d+\]$/, "")]?.push(valeur);
        }
        return [[Langue.tr("Adresse IP"), v["IP4.ADDRESS"]], [Langue.tr("Adresse IPv6"), v["IP6.ADDRESS"]], [Langue.tr("Passerelle"), v["IP4.GATEWAY"]],
            ["DNS", v["IP4.DNS"].concat(v["IP6.DNS"])], [Langue.tr("Adresse MAC"), v["GENERAL.HWADDR"]]]
            .filter(l => l[1].length > 0).map(l => ({ nom: l[0], valeur: l[1].join("\n") }));
    }

    Timer {
        interval: 3000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: lecture.running = true
    }
    Process {
        id: lecture
        command: ["nmcli", "-t", "-e", "no", "-f", "GENERAL.HWADDR,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS,IP6.DNS", "device", "show", root.carte]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = root.lire(text);
                // Rien de neuf : on garde les lignes, et le focus avec
                if (JSON.stringify(l) !== JSON.stringify(root.lignes))
                    root.lignes = l;
            }
        }
    }
    Timer {
        id: oubli
        interval: 1500
        onTriggered: root.copiee = ""
    }

    Repeater {
        model: root.lignes
        Item {
            id: ligne
            required property var modelData
            width: root.width
            height: Math.max(32, valeur.height + 8)
            Texte {
                x: Theme.espace.l
                anchors.verticalCenter: parent.verticalCenter
                text: ligne.modelData.nom
                color: Theme.texteSecondaire
            }
            Texte {
                id: valeur
                anchors.right: copier.left
                anchors.rightMargin: Theme.espace.s
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: ligne.modelData.valeur
            }
            BoutonRond {
                id: copier
                anchors.right: parent.right
                anchors.rightMargin: Theme.espace.l
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 28
                implicitHeight: 28
                fond: "transparent"
                icone: root.copiee === ligne.modelData.nom ? "coche" : "copier"
                Accessible.name: Langue.tr("Copier : %1", ligne.modelData.nom)
                onClicked: {
                    Quickshell.execDetached(["wl-copy", "--", ligne.modelData.valeur]);
                    root.copiee = ligne.modelData.nom;
                    oubli.restart();
                }
            }
        }
    }
}
