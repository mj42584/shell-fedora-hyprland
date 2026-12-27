import QtQuick
import Quickshell.Services.UPower
import qs
import qs.services

// Alerte urgente de batterie : reste tant que le chargeur n'est pas branché.
// En bulle, la croix la range dans la pastille (le point reste allumé) ; dans la liste, elle n'en a pas.
CarteNotif {
    iconeShell: "batterie"
    appli: Langue.tr("Énergie")
    titre: Langue.tr("Batterie presque vide")
    corps: Langue.tr("Il reste %1 %. Branche le chargeur.", Energie.pourcent)
    urgente: true
    fermable: bulle
    onFermer: Notifs.batterieRangee = true
    actions: Energie.profil === PowerProfile.PowerSaver ? [] : [{
            texte: Langue.tr("Activer l’économie d’énergie"),
            invoquer: () => Energie.choisirProfil(PowerProfile.PowerSaver)
        }]
}
