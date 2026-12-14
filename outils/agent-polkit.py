#!/usr/bin/env python3
"""Agent polkit du shell.

Quickshell 0.2 n'a pas encore de module polkit : ce petit agent s'enregistre auprès de polkit
pour la session et dialogue avec le shell en JSON, une ligne par message.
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


def envoyer(**message):
    sys.stdout.write(json.dumps(message, ensure_ascii=False) + "\n")
    sys.stdout.flush()


class Demande:
    """Une authentification en cours (une par cookie)."""

    def __init__(self, agent, cookie, identite, tache, infos):
        self.agent = agent
        self.cookie = cookie
        self.identite = identite
        self.tache = tache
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
            self.tache.return_boolean(True)
        else:
            self.tache.return_error(GLib.Error.new_literal(Polkit.error_quark(), "Annulé", Polkit.Error.CANCELLED))
        self.agent.demandes.pop(self.cookie, None)


class Agent(PolkitAgent.Listener):
    def __init__(self):
        super().__init__()
        self.demandes = {}

    def do_initiate_authentication(self, action_id, message, icon_name, details, cookie, identities, cancellable, callback, *donnees):
        tache = Gio.Task.new(self, cancellable, callback, donnees[0] if donnees else None)
        # L'utilisateur courant s'il fait partie des identités proposées, sinon la première (root…)
        uid = os.getuid()
        identite = next((i for i in identities if isinstance(i, Polkit.UnixUser) and i.get_uid() == uid), identities[0])
        try:
            nom = pwd.getpwuid(identite.get_uid())
            utilisateur = (nom.pw_gecos.split(",")[0] or nom.pw_name) if isinstance(identite, Polkit.UnixUser) else str(identite.to_string())
        except (KeyError, AttributeError):
            utilisateur = identite.to_string()
        infos = {
            "message": message,
            "action": action_id,
            "icone": icon_name,
            "utilisateur": utilisateur,
            "programme": (details.lookup("command_line") or details.lookup("program") or "") if details else "",
        }
        demande = Demande(self, cookie, identite, tache, infos)
        self.demandes[cookie] = demande
        if cancellable:
            cancellable.connect(lambda *_: GLib.idle_add(demande.terminer, False))
        demande.demarrer()

    def do_initiate_authentication_finish(self, resultat):
        return resultat.propagate_boolean()


def lire_stdin(source, _condition, agent):
    ligne = source.readline()
    if not ligne:
        GLib.idle_add(boucle.quit)
        return False
    try:
        m = json.loads(ligne)
    except ValueError:
        return True
    demande = agent.demandes.get(m.get("cookie"))
    if demande:
        if m.get("type") == "reponse":
            demande.repondre(m.get("motDePasse", ""))
        elif m.get("type") == "annuler":
            demande.terminer(False)
    return True


if __name__ == "__main__":
    agent = Agent()
    try:
        sujet = Polkit.UnixSession.new_for_process_sync(os.getpid(), None)
        agent.register(PolkitAgent.RegisterFlags.NONE, sujet, CHEMIN, None)
    except GLib.Error as e:
        envoyer(type="echec", message=e.message)
        sys.exit(1)
    envoyer(type="pret")
    boucle = GLib.MainLoop()
    GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, lire_stdin, agent)
    boucle.run()
