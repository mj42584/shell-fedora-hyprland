pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property var fr: Qt.locale("fr_FR")
    readonly property date maintenant: horloge.date
    // « lun. 14 déc. »
    readonly property string dateCourte: maintenant.toLocaleDateString(fr, "ddd d MMM")
    // « Lundi 14 décembre »
    readonly property string dateLongue: {
        const s = maintenant.toLocaleDateString(fr, "dddd d MMMM");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }
    readonly property string heure: Qt.formatTime(maintenant, "HH:mm")

    SystemClock {
        id: horloge
        precision: SystemClock.Minutes
    }
}
