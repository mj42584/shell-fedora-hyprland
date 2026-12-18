#!/usr/bin/env python3
"""Agent polkit du shell.

Quickshell 0.2 n'a pas encore de module polkit : ce petit agent s'enregistre auprès de polkit
pour la session et dialogue avec le shell en JSON, une ligne par message.
L'interface D-Bus de l'agent est servie directement (comme gnome-shell) : PolkitAgent.Listener
sous-classé en Python plantait dans auth_cb (le user_data C de son rappel asynchrone ne passe pas PyGObject).
  agent → shell (stdout) : demande, erreur, info, fini
  shell → agent (stdin)  : reponse, annuler
Dépendances Fedora : python3-gobject et polkit-libs (fournit PolkitAgent-1.0.typelib).
"""
import json
import os
import pwd
import sys

import gi

gi.require_version("Polkit", "1.0")
gi.require_version("PolkitAgent", "1.0")
from gi.repository import Gio, GLib, Polkit, PolkitAgent  # noqa: E402

CHEMIN = "/org/shellfedoraniri/PolicyKit1/AuthenticationAgent"
INTERFACE = """<node><interface name="org.freedesktop.PolicyKit1.AuthenticationAgent">
  <method name="BeginAuthentication">
    <arg type="s" name="action_id" direction="in"/><arg type="s" name="message" direction="in"/>
    <arg type="s" name="icon_name" direction="in"/><arg type="a{ss}" name="details" direction="in"/>
    <arg type="s" name="cookie" direction="in"/><arg type="a(sa{sv})" name="identities" direction="in"/>
  </method>
  <method name="CancelAuthentication"><arg type="s" name="cookie" direction="in"/></method>
</interface></node>"""
demandes = {}


def envoyer(**message):
    sys.stdout.write(json.dumps(message, ensure_ascii=False) + "\n")
    sys.stdout.flush()


class Demande:
    """Une authentification en cours (une par cookie)."""

    def __init__(self, cookie, identite, invocation, infos):
        self.cookie = cookie
        self.identite = identite
        self.invocation = invocation
        self.infos = infos
        self.session = None
        self.terminee = False

    def demarrer(self, erreur=""):
        self.a_demande = False
        self.session = PolkitAgent.Session.new(self.identite, self.cookie)
        self.session.connect("request", self.sur_requete)
        self.session.connect("show-error", lambda _s, t: envoyer(type="erreur", cookie=self.cookie, message=t))
        self.session.connect("show-info", lambda _s, t: envoyer(type="info", cookie=self.cookie, message=t))
        self.session.connect("completed", self.sur_fin)
        self.erreur = erreur
        self.session.initiate()

    def sur_requete(self, _session, invite, echo):
        self.a_demande = True
        envoyer(type="demande", cookie=self.cookie, invite=invite, echo=echo, erreur=self.erreur, **self.infos)

    def sur_fin(self, _session, obtenu):
        if self.terminee:
            return
        if obtenu:
            self.terminer(True)
        elif not self.a_demande:
            # Échec sans avoir demandé de mot de passe (assistant polkit absent…) : on abandonne
            envoyer(type="erreur", cookie=self.cookie, message="Authentification impossible.")
            self.terminer(False)
        else:
            # Comme GNOME : on redemande le mot de passe
            self.demarrer("Mot de passe incorrect. Veuillez réessayer.")

    def repondre(self, mot_de_passe):
        if self.session:
            self.session.response(mot_de_passe)

    def terminer(self, succes):
        if self.terminee:
            return
        self.terminee = True
        if self.session:
            self.session.cancel()
        envoyer(type="fini", cookie=self.cookie, succes=succes)
        if succes:
            self.invocation.return_value(None)
        else:
            self.invocation.return_dbus_error("org.freedesktop.PolicyKit1.Error.Cancelled", "Annulé")
        demandes.pop(self.cookie, None)


def commencer(action_id, message, icon_name, details, cookie, identites, invocation):
    # L'utilisateur courant s'il fait partie des identités proposées, sinon le premier (root…)
    uids = [int(d["uid"]) for genre, d in identites if genre == "unix-user"]
    if not uids:
        invocation.return_dbus_error("org.freedesktop.PolicyKit1.Error.Failed", "Aucun utilisateur à authentifier")
        return
    uid = os.getuid() if os.getuid() in uids else uids[0]
    try:
        nom = pwd.getpwuid(uid)
        utilisateur = nom.pw_gecos.split(",")[0] or nom.pw_name
    except KeyError:
        utilisateur = str(uid)
    infos = {
        "message": message,
        "action": action_id,
        "icone": icon_name,
        "utilisateur": utilisateur,
        "programme": details.get("command_line") or details.get("program") or "",
    }
    demande = Demande(cookie, Polkit.UnixUser.new(uid), invocation, infos)
    demandes[cookie] = demande
    demande.demarrer()


def appel(_connexion, _expediteur, _chemin, _interface, methode, params, invocation):
    if methode == "BeginAuthentication":
        commencer(*params.unpack(), invocation)
    elif methode == "CancelAuthentication":
        demande = demandes.get(params.unpack()[0])
        if demande:
            demande.terminer(False)
        invocation.return_value(None)


def lire_stdin(source, _condition):
    ligne = source.readline()
    if not ligne:
        GLib.idle_add(boucle.quit)
        return False
    try:
        m = json.loads(ligne)
    except ValueError:
        return True
    demande = demandes.get(m.get("cookie"))
    if demande:
        if m.get("type") == "reponse":
            demande.repondre(m.get("motDePasse", ""))
        elif m.get("type") == "annuler":
            demande.terminer(False)
    return True


if __name__ == "__main__":
    try:
        bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
        interface = Gio.DBusNodeInfo.new_for_xml(INTERFACE).interfaces[0]
        bus.register_object(CHEMIN, interface, appel, None, None)
        sujet = Polkit.UnixSession.new_for_process_sync(os.getpid(), None)
        Polkit.Authority.get_sync(None).register_authentication_agent_sync(sujet, os.environ.get("LANG", "C"), CHEMIN, None)
    except GLib.Error as e:
        envoyer(type="echec", message=e.message)
        sys.exit(1)
    envoyer(type="pret")
    boucle = GLib.MainLoop()
    GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, lire_stdin)
    boucle.run()
