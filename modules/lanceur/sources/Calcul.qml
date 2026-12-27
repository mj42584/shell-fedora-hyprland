import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Calculatrice et conversions, par qalc (paquet qalculate). Seul un vrai calcul ou « 5 km en miles » y est envoyé.
Source {
    id: root
    cle: "chercherCalcul"
    nom: Langue.tr("Calculatrice et conversions")
    description: Langue.tr("12*8, 15% * 80, 5 km en miles, 20 usd en eur")
    rubrique: Langue.tr("Calcul")

    readonly property var unites: ({ "c": "°C", "f": "°F", "livres": "lb", "livre": "lb", "pouces": "inch", "pouce": "inch", "pieds": "ft", "pied": "ft",
        "heures": "h", "heure": "h", "jours": "days", "jour": "day", "secondes": "s", "euros": "EUR", "euro": "EUR", "dollars": "USD", "dollar": "USD" })
    readonly property var devises: /€|\$|£|¥|\b(eur|usd|gbp|chf|cad|jpy|cny|aud|sek|nok|dkk|pln)\b/i

    // Le calcul pour qalc, "" si ce n'en est pas un
    readonly property string calcul: {
        const t = texte.replace(/^=/, "").trim().replace(/(\d)\s+(?=\d{3}(\D|$))/g, "$1").replace(/(\d),(?=\d)/g, "$1.");
        const c = t.match(/^(-?[\d.]+)\s*([a-zµ°€$£¥²³\/]+)\s+(?:en|to|in|vers)\s+([a-zµ°€$£¥²³\/]+)$/i);
        if (c) {
            const u = x => /^[a-z]{3}$/.test(x) && devises.test(x) ? x.toUpperCase() : unites[x.toLowerCase()] ?? x;
            // « - » : 3,1 mi plutôt que 3 mi + 188 yd
            return c[1] + " " + u(c[2]) + " to -" + u(c[3]);
        }
        const s = t.replace(/racine/g, "sqrt").replace(/(\d)\s*x\s*(?=\d)/g, "$1*");
        const reste = s.replace(/\b(sqrt|sin|cos|tan|ln|log|pi)\b|π/g, "");
        if (!/^[\d\s.+\-*\/^()×÷%!]*$/.test(reste) || !/\d|pi|π/.test(s) || !/.[+\-*\/^×÷%!]|\(/.test(s) || /[+\-*\/^×÷(]$/.test(s) || /^\d{4}-\d\d-\d\d$/.test(s))
            return "";
        return "(" + s + ")";
    }
    onCalculChanged: {
        resultats = [];
        qalc.running = false;
        if (calcul !== "")
            attente.restart();
        else
            attente.stop();
    }
    Timer {
        id: attente
        interval: 80
        onTriggered: {
            qalc.demande = root.calcul;
            qalc.command = ["qalc", "-t", root.calcul];
            qalc.running = true;
            if (root.devises.test(root.calcul))
                cours.running = true;
        }
    }

    Process {
        id: qalc
        property string demande
        environment: ({ LC_ALL: "C.UTF-8" })
        stdout: StdioCollector {
            onStreamFinished: if (qalc.demande === root.calcul) root.montrer(text.trim())
        }
    }
    // Cours des devises : ceux de la Banque centrale européenne, une fois par jour au plus
    Process {
        id: cours
        command: ["sh", "-c", "[ -n \"$(find \"$HOME/.local/share/qalculate\" \"$HOME/.cache/qalculate\" -name 'eurofxref*' -mtime -1 2>/dev/null)\" ] || { qalc -e -t 1 >/dev/null 2>&1; echo neuf; }"]
        stdout: StdioCollector {
            onStreamFinished: if (text !== "" && root.calcul !== "") attente.restart()
        }
    }

    function montrer(sortie) {
        const compact = s => s.replace(/\s|\(|\)/g, "");
        // Unité inconnue (« g²·km⁵ »), conversion impossible (« 5 km » rendu tel quel) ou message d'erreur
        if (sortie === "" || /[·\n:]/.test(sortie) || compact(calcul).startsWith(compact(sortie) + "to"))
            return;
        const m = sortie.match(/^(−|-)?([€$£¥]|[A-Z]{3} )([\d.]+)$/);
        const valeur = (m ? (m[1] ?? "") + Number(m[3]).toFixed(2) + " " + m[2].trim() : sortie).replace(".", Langue.locale.decimalPoint);
        resultats = [{ titre: valeur, sousTitre: texte, symbole: "accessories-calculator", role: Langue.tr("Copier"), action: () => Quickshell.execDetached(["wl-copy", "--", valeur]) }];
    }
}
