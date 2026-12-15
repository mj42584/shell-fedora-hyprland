pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Fonds d'écran : liste des images proposées, choix et couleurs (matugen).
// Le fond est dessiné par le shell (modules/fond/Fond.qml), plus besoin de swaybg ;
// on le choisit dans le lanceur en tapant « fond d'écran » (ou Super+Maj+W).
Singleton {
    id: root

    // Images trouvées dans Config.dossiersFonds (~ accepté), la lune du dépôt en tête
    readonly property string lune: Quickshell.shellPath("design/fond-lune.jpg").toString().replace(/^file:\/\//, "")
    property list<string> images: [lune]
    readonly property string actuel: Theme.fondEcran

    function chemin(d) {
        return d.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
    }

    function actualiser() {
        liste.running = false;
        liste.running = true;
    }
    Process {
        id: liste
        // Les noms de fichiers passent par $@ : jamais interprétés par le shell
        command: ["sh", "-c", "find -L \"$@\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' \\) 2>/dev/null | sort", "sh"].concat(Config.dossiersFonds.map(d => root.chemin(d)))
        stdout: StdioCollector {
            onStreamFinished: root.images = [root.lune].concat(text.split("\n").filter(l => l && l !== root.lune))
        }
    }
    Component.onCompleted: actualiser()
    Connections {
        target: Config
        function onDossiersFondsChanged() {
            root.actualiser();
        }
    }

    // Choisir un fond : le shell l'affiche aussitôt (fondu), puis matugen recolore le shell et les applis
    function choisir(image) {
        if (!image || image === actuel)
            return;
        Config.fondEcran = image === lune ? "" : image;
        if (Config.commandeCouleurs.length > 0)
            Quickshell.execDetached(Config.commandeCouleurs.concat([image]));
    }

    function nom(image) {
        return image === lune ? "La lune" : image.slice(image.lastIndexOf("/") + 1).replace(/\.[^.]+$/, "");
    }

    // Lanceur : « fond d'écran », « fonds », « wallpaper », « arrière-plan »… affichent les fonds ;
    // la suite de la requête filtre par nom (« fond lac »).
    function sansAccents(t) {
        return t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^a-z0-9]+/g, " ").trim();
    }
    readonly property list<string> motsCles: ["fond d ecran", "fonds d ecran", "fond", "fonds", "wallpaper", "wallpapers", "arriere plan", "papier peint"]
    function chercher(requete) {
        const q = sansAccents(requete.toLowerCase());
        if (q.length < 3)
            return [];
        // Le mot-clé le plus long tapé en entier, puis le reste comme filtre
        const entier = motsCles.filter(m => q === m || q.startsWith(m + " ")).sort((a, b) => b.length - a.length)[0];
        if (entier === undefined)
            return motsCles.some(m => m.startsWith(q)) ? images.slice() : [];
        const filtre = q.slice(entier.length).trim();
        return images.filter(i => sansAccents(nom(i).toLowerCase()).includes(filtre));
    }

    // Premier dossier des fonds, créé au besoin, ouvert dans le gestionnaire de fichiers
    readonly property string dossier: chemin(Config.dossiersFonds[0] ?? "~/Images")
    function ouvrirDossier() {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", dossier]);
    }

    function decaler(pas) {
        const i = images.indexOf(actuel);
        choisir(images[(i + pas + images.length) % images.length]);
    }

    IpcHandler {
        target: "fond"
        // Le lanceur, ouvert sur les fonds d'écran
        function basculer(): void {
            if (Etat.lanceurOuvert)
                Etat.lanceurOuvert = false;
            else
                Etat.ouvrirLanceur("Fond d'écran ");
        }
        function choisir(image: string): void {
            root.choisir(root.chemin(image));
        }
        function suivant(): void {
            root.decaler(1);
        }
        function precedent(): void {
            root.decaler(-1);
        }
        function actuel(): string {
            return root.actuel;
        }
    }
}
