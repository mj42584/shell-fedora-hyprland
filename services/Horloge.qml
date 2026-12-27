pragma Singleton

import QtQuick
import Quickshell
import qs

Singleton {
    readonly property date maintenant: horloge.date
    // « lun. 14 déc. »
    readonly property string dateCourte: Langue.date(maintenant, Langue.tr("ddd d MMM"))
    // « Lundi 14 décembre »
    readonly property string dateLongue: Langue.dateTitre(maintenant, Langue.tr("dddd d MMMM"))
    readonly property string heure: Qt.formatTime(maintenant, "HH:mm")

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }
}
