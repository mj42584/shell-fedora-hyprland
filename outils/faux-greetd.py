#!/usr/bin/env python3
"""Faux greetd pour essayer le greeter sans rien installer (outils/essai-greeter.sh).

Écoute sur le socket donné en argument et parle le protocole IPC de greetd
(longueur sur 4 octets, ordre natif, puis JSON). Mot de passe accepté : « test ».
start_session est seulement affiché : rien n'est lancé.
"""
import json
import os
import socket
import struct
import sys

chemin = sys.argv[1]
if os.path.exists(chemin):
    os.unlink(chemin)
serveur = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
serveur.bind(chemin)
serveur.listen(1)
print(f"faux greetd sur {chemin} (mot de passe : test)", flush=True)


def lire(c):
    entete = c.recv(4, socket.MSG_WAITALL)
    if len(entete) < 4:
        return None
    (n,) = struct.unpack("=I", entete)
    return json.loads(c.recv(n, socket.MSG_WAITALL))


def ecrire(c, msg):
    donnees = json.dumps(msg).encode()
    c.sendall(struct.pack("=I", len(donnees)) + donnees)


while True:
    c, _ = serveur.accept()
    while (msg := lire(c)) is not None:
        # Jamais le mot de passe dans la sortie
        print("<-", {k: ("***" if k == "response" else v) for k, v in msg.items()}, flush=True)
        t = msg.get("type")
        if t == "create_session":
            rep = {"type": "auth_message", "auth_message_type": "secret", "auth_message": "Password: "}
        elif t == "post_auth_message_response":
            if msg.get("response") == "test":
                rep = {"type": "success"}
            else:
                rep = {"type": "error", "error_type": "auth_error", "description": "pam_authenticate: AUTH_ERR"}
        else:
            rep = {"type": "success"}
        print("->", rep, flush=True)
        ecrire(c, rep)
    c.close()
