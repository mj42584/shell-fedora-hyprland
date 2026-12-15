pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Batterie (UPower) et mode d'alimentation (power-profiles-daemon).
Singleton {
    id: root

    readonly property UPowerDevice batterie: UPower.displayDevice
    readonly property bool presente: batterie?.isLaptopBattery ?? false
    readonly property real niveau: (batterie?.percentage ?? 0)   // 0 à 1
    readonly property int pourcent: Math.round(niveau * 100)
    readonly property bool enCharge: batterie?.state === UPowerDeviceState.Charging || batterie?.state === UPowerDeviceState.FullyCharged || batterie?.state === UPowerDeviceState.PendingCharge
    readonly property bool surBatterie: UPower.onBattery

    // Alerte urgente : reste affichée tant que le chargeur n'est pas branché
    readonly property int seuilCritique: 5
    readonly property bool critique: presente && surBatterie && pourcent <= seuilCritique

    readonly property string tempsRestant: {
        const s = enCharge ? batterie?.timeToFull : batterie?.timeToEmpty;
        if (!s || s <= 0)
            return "";
        const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        return (h > 0 ? h + " h " + String(m).padStart(2, "0") : m + " min") + (enCharge ? " avant la charge complète" : " restantes");
    }

    // Mode d'alimentation
    readonly property int profil: PowerProfiles.profile
    readonly property bool performanceDisponible: PowerProfiles.hasPerformanceProfile
    function choisirProfil(p) {
        PowerProfiles.profile = p;
    }
    readonly property var profils: [
        { valeur: PowerProfile.Performance, nom: "Performance", court: "Performance", icone: "power-profile-performance" },
        { valeur: PowerProfile.Balanced, nom: "Équilibré", court: "Équilibré", icone: "power-profile-balanced" },
        { valeur: PowerProfile.PowerSaver, nom: "Économie d’énergie", court: "Économie", icone: "power-profile-power-saver" }
    ].filter(p => p.valeur !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
    readonly property var profilActuel: profils.find(p => p.valeur === profil) ?? profils.find(p => p.valeur === PowerProfile.Balanced)
}
