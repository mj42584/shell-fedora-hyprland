import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.composants

// Page « Dock » : aperçu, réglages, applis épinglées
Page {
    Vignette {
        id: apercu
        visible: Config.dock
        width: parent.width
        height: 128
        chemin: Fonds.actuel
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - Theme.espace.m
            width: icones.width + 28
            height: Config.dockTaille + 28
            radius: Theme.arrondi.panneau
            color: Theme.panneau
            border.width: 1
            border.color: Theme.panneauBordure
            Row {
                id: icones
                x: 14
                y: 12
                spacing: 16
                Repeater {
                    // Celles qui tiennent dans l'aperçu
                    model: Dock.applis.slice(0, Math.floor((apercu.width - 60) / (Config.dockTaille + 16)) - 1)
                    Item {
                        id: appli
                        required property var modelData
                        width: Config.dockTaille
                        height: Config.dockTaille + 8
                        IconImage {
                            implicitSize: Config.dockTaille
                            source: Icones.chemin(appli.modelData.entree?.icon || appli.modelData.id, "application-x-executable")
                            asynchronous: true
                        }
                        Rectangle {
                            visible: Config.dockPoints && appli.modelData.fenetres.length > 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            width: appli.modelData.active ? 14 : 4
                            height: 4
                            radius: 2
                            color: appli.modelData.active ? Theme.accent : Theme.texteSecondaire
                        }
                    }
                }
                Item {
                    width: Config.dockTaille
                    height: Config.dockTaille
                    Icone {
                        anchors.centerIn: parent
                        nom: "view-app-grid"
                        taille: Math.round(Config.dockTaille * 2 / 3)
                    }
                }
            }
        }
    }

    Groupe {
        LigneBascule {
            premiere: true
            cle: "dock"
            titre: Langue.tr("Afficher le dock")
        }
        LigneSegments {
            visible: Config.dock
            cle: "dockMasque"
            titre: Langue.tr("Masquage")
            sousTitre: Langue.tr("Automatique : il monte quand la souris touche le bord bas")
            choix: [{ id: "auto", nom: Langue.tr("Automatique") }, { id: "toujours", nom: Langue.tr("Toujours visible") }]
        }
        LigneReglette {
            visible: Config.dock
            cle: "dockTaille"
            titre: Langue.tr("Taille des icônes")
            min: 24
            max: 56
            pas: 4
            unite: "px"
        }
        LigneBascule {
            visible: Config.dock
            cle: "dockPoints"
            titre: Langue.tr("Points sous les applis ouvertes")
        }
        LigneSegments {
            visible: Config.dock && Quickshell.screens.length > 1
            cle: "dockEcrans"
            titre: Langue.tr("Écrans")
            choix: [{ id: "tous", nom: Langue.tr("Tous") }, { id: "principal", nom: Langue.tr("Principal") }]
        }
    }

    Groupe {
        // Aussi sans dock : le lanceur les montre en premier
        titre: Langue.tr("Applications épinglées")
        LigneBloc {
            visible: epinglees.count === 0
            premiere: true
            titre: Langue.tr("Aucune : Ctrl+D sur une appli du lanceur l’épingle")
        }
        Repeater {
            id: epinglees
            model: Dock.applis.filter(a => a.epingle)
            LigneBloc {
                id: ligne
                required property var modelData
                required property int index
                premiere: index === 0
                titre: modelData.entree.name
                gauche: IconImage {
                    implicitSize: 24
                    source: Icones.chemin(ligne.modelData.entree.icon, "application-x-executable")
                }
                BoutonRond {
                    implicitWidth: 32
                    implicitHeight: 32
                    enabled: ligne.index > 0
                    opacity: enabled ? 1 : 0.35
                    fond: "transparent"
                    icone: "go-up"
                    Accessible.name: Langue.tr("Avancer %1", ligne.titre)
                    onClicked: Dock.avancer(ligne.modelData.id)
                }
                BoutonRond {
                    implicitWidth: 32
                    implicitHeight: 32
                    icone: "fermer"
                    Accessible.name: Langue.tr("Retirer %1 du dock", ligne.titre)
                    onClicked: Dock.basculerEpingle(ligne.modelData.id)
                }
            }
        }
    }
}
