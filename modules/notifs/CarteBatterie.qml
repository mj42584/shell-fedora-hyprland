import QtQuick
import Quickshell.Services.UPower
import qs
import qs.services

// Alerte urgente de batterie : reste tant que le chargeur n'est pas branché, sans bouton Ignorer
CarteNotif {
    iconeShell: "batterie"
    appli: "Système · Urgent"
    titre: "Batterie très faible"
    corps: Energie.pourcent + " % restants. Branchez le chargeur."
    urgente: true
    fermable: false
    actions: Energie.profil === PowerProfile.PowerSaver ? [] : [{
            texte: "Activer l’économie d’énergie",
            invoquer: () => Energie.choisirProfil(PowerProfile.PowerSaver)
        }]
}
