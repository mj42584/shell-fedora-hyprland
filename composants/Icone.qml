import QtQuick
import QtQuick.Shapes
import qs

// Icône symbolique du shell : un trait monochrome (viewBox 24), couleur du texte par défaut.
// Un seul jeu, embarqué ici (tracés repris de la maquette).
Item {
    id: root

    property string nom
    property color couleur: Theme.texte
    property real taille: 16
    property real trait: 2

    implicitWidth: taille
    implicitHeight: taille

    readonly property var traces: ({
        "wifi": "M5 12.55a11 11 0 0 1 14 0M1.5 9a16 16 0 0 1 21 0M8.5 16.1a6 6 0 0 1 7 0M12 20h.01",
        "wifi-off": "M5 12.55a11 11 0 0 1 14 0M1.5 9a16 16 0 0 1 21 0M8.5 16.1a6 6 0 0 1 7 0M12 20h.01M2 2l20 20",
        "bluetooth": "m6.5 6.5 11 11L12 23V1l5.5 5.5-11 11",
        "energie": "M12 14l4-4M3.3 17a9 9 0 1 1 17.4 0",
        "nuit": "M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z",
        "sombre": "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM12 3v18M12 7h4M12 11h5M12 15h4",
        "deranger": "M6 8a6 6 0 0 1 9.3-5M18 8c0 7 3 9 3 9H9M3 3l18 18M10.3 21a1.9 1.9 0 0 0 3.4 0",
        "avion": "M2 16l8-4V5a2 2 0 0 1 4 0v7l8 4v2l-8-2v3l3 2v1l-5-1-5 1v-1l3-2v-3l-8 2z",
        "barre": "M3 4h18v16H3zM9 7.5h6",
        "capture": "M3 7V5a2 2 0 0 1 2-2h2M17 3h2a2 2 0 0 1 2 2v2M21 17v2a2 2 0 0 1-2 2h-2M7 21H5a2 2 0 0 1-2-2v-2M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6",
        "parametres": "M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1 7 17M17 7l2.1-2.1",
        "verrou": "M4 11h16v10H4zM8 11V7a4 4 0 0 1 8 0v4",
        "eteindre": "M18.4 6.6a9 9 0 1 1-12.8 0M12 2v10",
        "son": "M11 5 6 9H2v6h4l5 4V5zM15.5 8.5a5 5 0 0 1 0 7M19 5a10 10 0 0 1 0 14",
        "son-faible": "M11 5 6 9H2v6h4l5 4V5zM15.5 8.5a5 5 0 0 1 0 7",
        "muet": "M11 5 6 9H2v6h4l5 4V5zM16 9l6 6M22 9l-6 6",
        "casque": "M3 14v-2a9 9 0 0 1 18 0v2M21 15v3a2 2 0 0 1-2 2h-1v-6h3zM3 15v3a2 2 0 0 0 2 2h1v-6H3z",
        "micro": "M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V6a3 3 0 0 1 3-3zM5 11a7 7 0 0 0 14 0M12 18v3",
        "camera": "M23 7l-7 5 7 5V7zM1 5h15v14H1z",
        "ecran": "M2 4h20v13H2zM8 21h8M12 17v4",
        "soleil": "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8zM12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4",
        "droite": "m9 6 6 6-6 6",
        "gauche": "m15 6-6 6 6 6",
        "bas": "m6 9 6 6 6-6",
        "coche": "m5 12 5 5 9-10",
        "fermer": "M18 6 6 18M6 6l12 12",
        "chercher": "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14zM20 20l-4.3-4.3",
        "utilisateur": "M12 4a4 4 0 1 0 0 8a4 4 0 1 0 0-8zM4 21a8 8 0 0 1 16 0",
        "fleche": "M5 12h14M13 6l6 6-6 6",
        "clavier": "M2 6h20v12H2zM6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10",
        "bulle": "M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z",
        "filaire": "M9 2h6v6H9zM12 8v5M5 13h14M5 13v4M19 13v4M12 13v4M3 17h4v5H3zM10 17h4v5h-4zM17 17h4v5h-4z",
        "batterie": "M3 7h15a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2zM23 11v2M5 10v4",
        "eclair": "M13 2 4 14h7l-1 8 9-12h-7z"
    })

    Shape {
        width: 24
        height: 24
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            xScale: root.taille / 24
            yScale: root.taille / 24
        }

        ShapePath {
            strokeColor: root.couleur
            strokeWidth: root.trait
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: root.traces[root.nom] ?? ""
            }
        }
    }
}
