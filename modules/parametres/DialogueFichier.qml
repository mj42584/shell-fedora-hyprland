import QtQuick
import Quickshell.Io

// Choix d'un fichier ou d'un dossier : la boîte de dialogue de GNOME, par zenity
Process {
    id: root
    signal choisi(string chemin)

    readonly property var images: ["--file-filter=Images | *.jpg *.jpeg *.png *.webp *.avif *.JPG *.JPEG *.PNG *.WEBP *.AVIF"]
    function demander(titre, options) {
        command = ["zenity", "--file-selection", "--title=" + titre].concat(options);
        running = true;
    }
    stdout: StdioCollector {
        onStreamFinished: {
            const chemin = text.replace(/\n$/, "");
            if (chemin !== "")   // vide : annulé
                root.choisi(chemin);
        }
    }
}
