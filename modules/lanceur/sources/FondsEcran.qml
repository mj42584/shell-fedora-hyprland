import Quickshell
import qs.services

// « fond d'écran » ou « wallpaper » : les images du dossier ; Ctrl+W (lanceur) en fait le fond d'écran
Source {
    cle: "chercherFonds"
    nom: "Fonds d’écran"
    description: "Taper « fond d’écran » ou « wallpaper » ; Ctrl+W applique"
    rubrique: "Wallpaper"
    resultats: !Fonds.demande(texte) ? [] : Fonds.images.map(c => ({ titre: c.split("/").pop(), sousTitre: c === Fonds.actuel ? "Fond d’écran actuel" : c.slice(0, c.lastIndexOf("/")).replace(Quickshell.env("HOME"), "~"),
        miniature: c, fond: c, role: "Ouvrir", action: () => Quickshell.execDetached(["xdg-open", c]) }))
}
