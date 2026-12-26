#!/usr/bin/env python3
"""Faux NetworkManager, pour essayer le réseau du shell sans toucher à la vraie connexion (paquets python3-dbus et python3-gobject).

À lancer sur un bus privé, jamais sur le vrai bus système :
  dbus-run-session -- sh -c 'export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS; outils/faux-nm.py & qs -p .'
Réseaux : Maison (connu, connecté), Bureau (connu, mot de passe périmé), Vacances (connu, absent), Voisin (WPA2), Cafe (ouvert), Muet (pas d'adresse IP),
Entreprise (802.1X). Le bon mot de passe est « bonmotdepasse ». Chaque appel reçu est écrit sur la sortie.
"""
import os
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

NM = "org.freedesktop.NetworkManager"
RACINE = "/org/freedesktop/NetworkManager"
BON = "bonmotdepasse"
PSK, EAP = 0x100, 0x200


def dire(*mots):
    print(*mots, flush=True)


class Objet(dbus.service.Object):
    """Objet D-Bus avec ses propriétés ; les écritures préviennent les clients."""

    def __init__(self, chemin, **props):
        super().__init__(bus, chemin)
        self.chemin = dbus.ObjectPath(chemin)
        self.props = {i.replace("_", "."): dict(p) for i, p in props.items()}

    def mettre(self, interface, **valeurs):
        self.props[interface].update(valeurs)
        self.PropertiesChanged(interface, valeurs, [])

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, i, p):
        return self.props[i][p]

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, i):
        return self.props.get(i, {})

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ssv")
    def Set(self, i, p, v):
        dire("Set", p, v)
        self.mettre(i, **{p: v})

    @dbus.service.signal(dbus.PROPERTIES_IFACE, signature="sa{sv}as")
    def PropertiesChanged(self, i, v, x):
        pass


class Borne(Objet):
    def __init__(self, n, ssid, force, cles):
        super().__init__(f"{RACINE}/AccessPoint/{n}")
        self.ssid = ssid
        self.props = {NM + ".AccessPoint": {
            "Ssid": dbus.ByteArray(ssid.encode()), "Strength": dbus.Byte(force), "Flags": dbus.UInt32(1 if cles else 0),
            "WpaFlags": dbus.UInt32(0), "RsnFlags": dbus.UInt32(cles | 0x88 if cles else 0), "Frequency": dbus.UInt32(5180),
            "HwAddress": f"02:00:00:00:00:{n:02x}", "Mode": dbus.UInt32(2), "MaxBitrate": dbus.UInt32(540000),
            "Bandwidth": dbus.UInt32(80), "LastSeen": dbus.Int32(1)}}


class Profil(Objet):
    nombre = 0

    def __init__(self, nom, type_, psk=None, cles=0):
        Profil.nombre += 1
        super().__init__(f"{RACINE}/Settings/{Profil.nombre}")
        self.nom, self.psk = nom, psk
        self.props = {NM + ".Settings.Connection": {"Unsaved": False, "Flags": dbus.UInt32(0), "Filename": ""}}
        self.reglages = {"connection": {"id": nom, "uuid": f"0000-{Profil.nombre}", "type": type_, "timestamp": dbus.UInt64(Profil.nombre)}}
        if type_ == "802-11-wireless":
            self.reglages[type_] = {"ssid": dbus.ByteArray(nom.encode()), "mode": "infrastructure"}
            if cles:
                self.reglages["802-11-wireless-security"] = {"key-mgmt": "wpa-psk"}

    @dbus.service.method(NM + ".Settings.Connection", out_signature="a{sa{sv}}")
    def GetSettings(self):
        return self.reglages

    @dbus.service.method(NM + ".Settings.Connection", in_signature="s", out_signature="a{sa{sv}}")
    def GetSecrets(self, _):
        return {}

    @dbus.service.method(NM + ".Settings.Connection", in_signature="a{sa{sv}}")
    def Update(self, r):
        dire("Update", self.nom, sorted(r))
        self.psk = r.get("802-11-wireless-security", {}).get("psk", self.psk)
        self.reglages["connection"] = r["connection"]
        self.Updated()

    @dbus.service.method(NM + ".Settings.Connection", in_signature="a{sa{sv}}ua{sv}", out_signature="a{sv}")
    def Update2(self, r, _drapeaux, _args):
        self.Update(r)
        return {}

    @dbus.service.method(NM + ".Settings.Connection")
    def Delete(self):
        dire("Delete", self.nom)
        for c in (wifi, cable):
            if c.active and c.active.profil is self:
                c.arreter(38, 11)
                GLib.timeout_add(300, c.automatique)
        profils.remove(self)
        reglages.mettre(NM + ".Settings", Connections=chemins(profils))
        for c in (wifi, cable):
            c.proposer()
        self.Removed()
        reglages.ConnectionRemoved(self.chemin)
        self.remove_from_connection()

    @dbus.service.signal(NM + ".Settings.Connection")
    def Updated(self):
        pass

    @dbus.service.signal(NM + ".Settings.Connection")
    def Removed(self):
        pass


class Active(Objet):
    nombre = 0

    def __init__(self, carte, profil, borne):
        Active.nombre += 1
        super().__init__(f"{RACINE}/ActiveConnection/{Active.nombre}")
        self.profil, self.borne = profil, borne
        self.props = {NM + ".Connection.Active": {
            "Connection": profil.chemin, "SpecificObject": borne.chemin if borne else dbus.ObjectPath("/"), "Id": profil.nom,
            "Uuid": profil.reglages["connection"]["uuid"], "Type": profil.reglages["connection"]["type"],
            "Devices": dbus.Array([carte.chemin], signature="o"), "State": dbus.UInt32(1), "StateFlags": dbus.UInt32(0), "Default": False, "Default6": False}}

    @dbus.service.signal(NM + ".Connection.Active", signature="uu")
    def StateChanged(self, etat, raison):
        pass

    def etat(self, etat, raison):
        self.mettre(NM + ".Connection.Active", State=dbus.UInt32(etat))
        self.StateChanged(etat, raison)


class Carte(Objet):
    def __init__(self, nom, type_, **sienne):
        super().__init__(f"{RACINE}/Devices/{type_}")
        self.active, self.etat, self.minuteur = None, 30, 0
        self.type = "802-3-ethernet" if type_ == 1 else "802-11-wireless"
        self.props = {NM + ".Device": {
            "DeviceType": dbus.UInt32(type_), "Interface": nom, "IpInterface": nom, "Managed": True, "Autoconnect": True, "Real": True,
            "State": dbus.UInt32(30), "StateReason": (dbus.UInt32(30), dbus.UInt32(0)), "ActiveConnection": dbus.ObjectPath("/"),
            "AvailableConnections": dbus.Array([], signature="o"), "Capabilities": dbus.UInt32(3), "HwAddress": "02:00:00:00:01:00",
            "InterfaceFlags": dbus.UInt32(0x10003 if type_ == 2 or "cable" in sys.argv else 3), "Driver": "faux", "Udi": "", "Path": ""}}
        self.props[NM + (".Device.Wired" if type_ == 1 else ".Device.Wireless")] = sienne

    @dbus.service.signal(NM + ".Device", signature="uuu")
    def StateChanged(self, neuf, ancien, raison):
        pass

    @dbus.service.method(NM + ".Device")
    def Disconnect(self):
        dire("Disconnect", self.type)
        self.arreter(39, 2)

    @dbus.service.method(NM + ".Device.Wireless", in_signature="a{sv}")
    def RequestScan(self, _):
        dire("RequestScan")

    @dbus.service.method(NM + ".Device.Wireless", out_signature="ao")
    def GetAllAccessPoints(self):
        return chemins(bornes)

    @dbus.service.method(NM + ".Device.Wireless", out_signature="ao")
    def GetAccessPoints(self):
        return chemins(bornes)

    @dbus.service.signal(NM + ".Device.Wireless", signature="o")
    def AccessPointRemoved(self, borne):
        pass

    def changer(self, etat, raison=0):
        ancien, self.etat = self.etat, etat
        self.mettre(NM + ".Device", State=dbus.UInt32(etat), StateReason=(dbus.UInt32(etat), dbus.UInt32(raison)))
        self.StateChanged(etat, ancien, raison)

    def proposer(self):
        self.mettre(NM + ".Device", AvailableConnections=chemins(p for p in profils if p.reglages["connection"]["type"] == self.type))

    def arreter(self, raison_carte=0, raison=3, echec=False):
        if self.minuteur:
            GLib.source_remove(self.minuteur)
            self.minuteur = 0
        vieille, self.active = self.active, None
        if echec:
            self.changer(120, raison_carte)
        if vieille:
            vieille.etat(4, raison)
        self.changer(30, 0 if echec else raison_carte)
        self.mettre(NM + ".Device", ActiveConnection=dbus.ObjectPath("/"))
        actives()
        if vieille:
            GLib.timeout_add(200, lambda: vieille.remove_from_connection())

    def activer(self, profil, borne):
        if self.active:
            self.arreter(60, 3)
        self.active = Active(self, profil, borne)
        actives()
        self.mettre(NM + ".Device", ActiveConnection=self.active.chemin)
        self.changer(40)
        self.changer(50)
        self.active.etat(1, 0)
        self.minuteur = GLib.timeout_add(DUREE, self.aboutir)
        return self.active

    def aboutir(self):
        self.minuteur = 0
        p, b = self.active.profil, self.active.borne
        raison = 0
        if b and b.props[NM + ".AccessPoint"]["RsnFlags"] and p.psk != BON:
            self.changer(60, 8)
            raison = 7
        elif p.nom == "Muet":
            self.changer(70)
            raison = 5
        if raison:
            dire("Échec", p.nom, raison)
            self.arreter(raison, 3, echec=True)
            GLib.timeout_add(1000, self.automatique)
        else:
            self.changer(70)
            self.changer(100)
            self.active.etat(2, 1)
            dire("Connecté", p.nom)
        return False

    def automatique(self):
        """Comme NetworkManager : sans connexion, il reprend un réseau connu"""
        if self is wifi and not self.active:
            for p in profils:
                if p.nom == "Maison":
                    self.activer(p, next(b for b in bornes if b.ssid == "Maison"))
        return False


class Reglages(Objet):
    @dbus.service.method(NM + ".Settings", out_signature="ao")
    def ListConnections(self):
        return chemins(profils)

    @dbus.service.signal(NM + ".Settings", signature="o")
    def NewConnection(self, c):
        pass

    @dbus.service.signal(NM + ".Settings", signature="o")
    def ConnectionRemoved(self, c):
        pass


class Gestionnaire(Objet):
    @dbus.service.method(NM, out_signature="ao")
    def GetDevices(self):
        return chemins([wifi, cable])

    @dbus.service.method(NM, out_signature="ao")
    def GetAllDevices(self):
        return chemins([wifi, cable])

    @dbus.service.method(NM, out_signature="u")
    def CheckConnectivity(self):
        dire("CheckConnectivity")
        return self.props[NM]["Connectivity"]

    # Pour les essais : 2 page de connexion, 3 sans Internet, 4 tout va bien
    #   dbus-send --print-reply --dest=org.freedesktop.NetworkManager /org/freedesktop/NetworkManager shell.essai.Internet uint32:2
    @dbus.service.method("shell.essai", in_signature="u")
    def Internet(self, n):
        self.mettre(NM, Connectivity=n)

    @dbus.service.method(NM, in_signature="ooo", out_signature="o")
    def ActivateConnection(self, c, carte, borne):
        p = next(p for p in profils if p.chemin == c)
        dire("Activate", p.nom)
        d = wifi if carte == wifi.chemin else cable
        b = next((b for b in bornes if b.chemin == borne or b.ssid == p.nom), None) if d is wifi else None
        return d.activer(p, b).chemin

    @dbus.service.method(NM, in_signature="a{sa{sv}}oo", out_signature="oo")
    def AddAndActivateConnection(self, r, carte, borne):
        b = next(b for b in bornes if b.chemin == borne)
        cles = b.props[NM + ".AccessPoint"]["RsnFlags"]
        dire("AddAndActivate", b.ssid)
        p = ajouter(Profil(b.ssid, "802-11-wireless", r.get("802-11-wireless-security", {}).get("psk"), cles))
        return p.chemin, wifi.activer(p, b).chemin


def chemins(objets):
    return dbus.Array([o.chemin for o in objets], signature="o")


def actives():
    gestionnaire.mettre(NM, ActiveConnections=chemins(c.active for c in (wifi, cable) if c.active))


def ajouter(profil):
    profils.append(profil)
    reglages.mettre(NM + ".Settings", Connections=chemins(profils))
    reglages.NewConnection(profil.chemin)
    for c in (wifi, cable):
        c.proposer()
    return profil


adresse = os.environ.get("DBUS_SYSTEM_BUS_ADDRESS")
if not adresse or "/run/dbus/system_bus_socket" in adresse:
    sys.exit("Bus privé demandé (DBUS_SYSTEM_BUS_ADDRESS) : voir l'aide en tête du fichier.")
DUREE = int(os.environ.get("DUREE", "1500"))
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.bus.BusConnection(adresse)
nom = dbus.service.BusName(NM, bus)
bornes = [Borne(n, *b) for n, b in enumerate([("Maison", 82, PSK), ("Voisin", 60, PSK), ("Cafe", 45, 0), ("Bureau", 30, PSK), ("Muet", 20, 0), ("Entreprise", 70, EAP)])]
profils = []
reglages = Reglages(RACINE + "/Settings")
reglages.props = {NM + ".Settings": {"Connections": chemins([]), "Hostname": "essai", "CanModify": True}}
gestionnaire = Gestionnaire(RACINE)
gestionnaire.props = {NM: {
    "WirelessEnabled": True, "WirelessHardwareEnabled": True, "NetworkingEnabled": True, "ActiveConnections": chemins([]), "Version": "1.58.1",
    "Connectivity": dbus.UInt32(4), "ConnectivityCheckAvailable": True, "ConnectivityCheckEnabled": True, "State": dbus.UInt32(70)}}
wifi = Carte("wlan0", 2, AccessPoints=chemins(bornes), ActiveAccessPoint=dbus.ObjectPath("/"), Mode=dbus.UInt32(2), LastScan=dbus.Int64(1),
             WirelessCapabilities=dbus.UInt32(0xFFFF), HwAddress="02:00:00:00:01:00", PermHwAddress="02:00:00:00:01:00", Bitrate=dbus.UInt32(540000))
cable = Carte("eth0", 1, Carrier="cable" in sys.argv, Speed=dbus.UInt32(2500), HwAddress="02:00:00:00:02:00", PermHwAddress="02:00:00:00:02:00")
gestionnaire.props[NM]["Devices"] = gestionnaire.props[NM]["AllDevices"] = chemins([wifi, cable])
ajouter(Profil("Maison", "802-11-wireless", BON, PSK))
ajouter(Profil("Bureau", "802-11-wireless", "perime123", PSK))
ajouter(Profil("Vacances", "802-11-wireless", BON, PSK))  # connu, hors de portée
wifi.automatique()
if "cable" in sys.argv:
    cable.activer(ajouter(Profil("Filaire", "802-3-ethernet")), None)
GLib.MainLoop().run()
