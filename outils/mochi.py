#!/usr/bin/env python3
"""Réactions de Mochi (docs/mochi.md) sous Hyprland, à la place de son extension GNOME Shell (mochi-typing@miflow13).

Mochi écoute le nom D-Bus de l'extension : ce script le prend et envoie les mêmes signaux, d'après les événements de Hyprland
(fenêtre active, et « mochi-… » posés par hyprland/shell-fedora-hyprland.lua) et swayidle (absence).
Comme l'extension, il ne transmet que des catégories : ni titre, ni nom d'appli, ni touche. « --test » vérifie le script.
"""
import json
import os
import re
import socket
import subprocess
import sys
import time

NOM = "io.github.mochi_desktop.Mochi.TypingMonitor"
CHEMIN = "/io/github/mochi_desktop/Mochi/TypingMonitor"
XML = f"""<node><interface name="{NOM}"><method name="GetState">
<arg type="b" direction="out"/><arg type="b" direction="out"/><arg type="b" direction="out"/><arg type="s" direction="out"/>
</method></interface></node>"""

# Repris de l'extension, dans son ordre : la première qui convient gagne
CATEGORIES = [(nom, re.compile(motif)) for nom, motif in (
    ("pixel_art", "pixelorama"),
    ("vscode", "code|visual-studio-code"),
    ("editor", r"codium|cursor|zed|sublime[_-]text|gnome[.-]builder|jetbrains-|pycharm|idea|kate"),
    ("terminal", r"gnome[.-]terminal|ptyxis|kitty|alacritty|wezterm|gnome\.console|kgx|konsole|foot"),
    ("browser", r"chrom|firefox|brave|vivaldi|microsoft[.-]edge|msedge"),
    ("media", "vlc|mpv|celluloid|totem|showtime"),
)]
FICHIERS = re.compile("nautilus|dolphin|thunar|nemo|pcmanfm|caja")
SUFFIXE_NAVIGATEUR = re.compile(r" [-–—] (google chrome|chromium|chrome|mozilla firefox|firefox|brave|vivaldi|microsoft edge)$")
YOUTUBE = re.compile(r"(^|.* [-–—] )youtube$")
COMPTEUR = re.compile(r"^\(\d+\+?\)\s*")   # « (3) Messages » : un non lu de plus n'est pas un autre onglet
DEMANDES = {"mochi-touche": "Pulse", "mochi-catalogue": "EmoteCatalogueRequested", "mochi-labo": "DeveloperMenuRequested"}
ABSENCE = 120   # secondes, comme l'extension


def categorie(classe, titre):
    classe = classe.lower()
    nom = next((n for n, motif in CATEGORIES if motif.search(classe)), "unknown")
    if nom == "browser":
        t = titre.strip().lower()
        if "youtube music" not in t and YOUTUBE.match(SUFFIXE_NAVIGATEUR.sub("", t)):
            return "media"
    return nom


class Etat:
    """Fenêtre active et présence ; envoyer(signal, catégorie ou None) reçoit ce qui change."""

    def __init__(self, envoyer):
        self.envoyer = envoyer
        self.categorie = "unknown"
        self.fichiers = self.youtube = self.absent = False
        self.calme = False       # rien touché depuis 2 s : un titre qui change alors n'est pas un changement d'onglet
        self.touche = False      # une touche depuis le dernier calme
        self.curseur = ""        # sa position au dernier calme
        self.derniere = 0        # heure du dernier calme qui suit une vraie activité
        self.adresse = ""        # dernière vraie fenêtre
        self.titre = ""
        self.attente = ("", "")  # activewindow donne classe et titre, activewindowv2 l'adresse juste après

    def evenement(self, ligne):
        nom, _, donnees = ligne.partition(">>")
        if nom == "activewindow":
            self.attente = donnees.partition(",")[::2]
        elif nom == "activewindowv2":
            self.fenetre(donnees, *self.attente)
        elif nom == "custom" and donnees in DEMANDES:
            if donnees == "mochi-touche":
                self.touche = True
                self.changer_absence(False)
            self.envoyer(DEMANDES[donnees], None)

    def fenetre(self, adresse, classe, titre):
        if classe == "mochi":
            return
        avant = self.categorie
        self.categorie = categorie(classe, titre)
        fichiers = bool(FICHIERS.search(classe.lower()))
        youtube = self.categorie == "media" and categorie(classe, "") == "browser"
        if fichiers != self.fichiers:
            self.fichiers = fichiers
            self.envoyer("FileBrowsingStarted" if fichiers else "FileBrowsingStopped", None)
        if youtube != self.youtube:
            self.youtube = youtube
            self.envoyer("YouTubeFocusedStarted" if youtube else "YouTubeFocusedStopped", None)
        if self.categorie != avant:
            self.envoyer("AppCategoryChanged", self.categorie)
        if not adresse:
            return
        titre = COMPTEUR.sub("", titre.strip())
        if adresse != self.adresse:
            self.envoyer("AppFocusChanged", self.categorie)
        elif self.categorie == "browser" and titre != self.titre and not self.calme:
            self.envoyer("BrowserTabChanged", None)
        self.adresse, self.titre = adresse, titre

    def presence(self, mot, curseur, heure):
        """« calme » ou « actif », de swayidle. Hyprland fait repartir l'inactivité de zéro à chaque fenêtre ouverte ou fermée,
        donc à chaque bulle de Mochi, qui ne dormirait jamais et empêcherait le verrouillage : seuls une touche ou un curseur
        qui a bougé comptent ici. Une fois absent, Mochi se tait et l'inactivité peut avancer."""
        # shortcut: clics et molette sans bouger la souris ne comptent pas, à revoir si Hyprland les signale un jour
        self.calme = mot == "calme"
        vraie = self.touche or curseur != self.curseur
        if vraie:
            self.changer_absence(False)
        if self.calme:
            if vraie:
                self.derniere = heure
            self.touche, self.curseur = False, curseur

    def verifier_absence(self, heure):
        if self.calme and heure - self.derniere >= ABSENCE:   # jamais calme pendant une vidéo : elle retient l'inactivité
            self.changer_absence(True)

    def changer_absence(self, absent):
        if absent != self.absent:
            self.absent = absent
            self.envoyer("UserIdle" if absent else "UserActive", None)


def main():
    from gi.repository import Gio, GLib
    boucle = GLib.MainLoop()
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    etat = Etat(lambda signal, valeur: bus.emit_signal(None, CHEMIN, NOM, signal, valeur and GLib.Variant("(s)", (valeur,))))

    def repondre(*args):
        args[-1].return_value(GLib.Variant("(bbbs)", (etat.absent, etat.fichiers, etat.youtube, etat.categorie)))
    bus.register_object(CHEMIN, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], repondre)

    def lire(flux, traiter):
        """Une ligne à la fois ; à la fin du flux (Hyprland ou swayidle arrêté), le script s'arrête."""
        def recue(flux, resultat):
            try:
                ligne = flux.read_line_finish(resultat)[0]
            except GLib.Error:
                ligne = b""
            if not ligne:   # b"" à la fin du flux
                boucle.quit()
                return
            traiter(ligne.decode(errors="replace"))
            flux.read_line_async(GLib.PRIORITY_DEFAULT, None, recue)
        flux.read_line_async(GLib.PRIORITY_DEFAULT, None, recue)

    prises = f"{os.environ['XDG_RUNTIME_DIR']}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}"
    connexion = Gio.SocketClient().connect(Gio.UnixSocketAddress.new(f"{prises}/.socket2.sock"))

    def curseur():
        try:
            with socket.socket(socket.AF_UNIX) as s:
                s.settimeout(1)
                s.connect(f"{prises}/.socket.sock")
                s.sendall(b"cursorpos")
                return s.recv(64).decode()
        except OSError:
            return ""

    def verifier():
        etat.verifier_absence(time.monotonic())
        return GLib.SOURCE_CONTINUE
    try:
        f = json.loads(subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, text=True).stdout)
        etat.fenetre(f["address"].removeprefix("0x"), f["class"], f["title"])
    except (ValueError, KeyError):
        pass   # aucune fenêtre active
    lire(Gio.DataInputStream.new(connexion.get_input_stream()), etat.evenement)
    # setpriv : swayidle s'arrête avec le script
    veille = Gio.Subprocess.new(["setpriv", "--pdeathsig", "TERM", "swayidle", "-w", "timeout", "2", "echo calme", "resume", "echo actif"],
                                Gio.SubprocessFlags.STDOUT_PIPE)
    lire(Gio.DataInputStream.new(veille.get_stdout_pipe()), lambda mot: etat.presence(mot, curseur(), time.monotonic()))
    GLib.timeout_add_seconds(5, verifier)
    # Nom déjà pris (script déjà lancé) ou perdu : rien à faire de plus
    Gio.bus_own_name_on_connection(bus, NOM, Gio.BusNameOwnerFlags.DO_NOT_QUEUE, None, lambda *_: boucle.quit())
    boucle.run()


def test():
    assert categorie("org.gnome.Ptyxis", "") == "terminal"
    assert categorie("Code", "") == "vscode"
    assert categorie("VSCodium", "") == "editor"
    assert categorie("firefox", "Chat - YouTube — Mozilla Firefox") == "media"
    assert categorie("google-chrome", "YouTube - Google Chrome") == "media"
    assert categorie("firefox", "Titre - YouTube Music — Mozilla Firefox") == "browser"
    assert categorie("firefox", "Que penser de YouTube ? — Mozilla Firefox") == "browser"
    recus = []
    e = Etat(lambda s, v: recus.append((s, v)))

    def envoyes(*lignes):
        recus.clear()
        for ligne in lignes:
            e.evenement(ligne)
        return list(recus)
    assert envoyes("activewindow>>firefox,Un, deux — Mozilla Firefox", "activewindowv2>>a") == [("AppCategoryChanged", "browser"), ("AppFocusChanged", "browser")]
    assert envoyes("activewindow>>firefox,(3) Un, deux — Mozilla Firefox", "activewindowv2>>a") == []
    assert envoyes("activewindow>>firefox,Trois — Mozilla Firefox", "activewindowv2>>a") == [("BrowserTabChanged", None)]
    e.presence("calme", "1, 1", 0)
    assert envoyes("activewindow>>firefox,Quatre — Mozilla Firefox", "activewindowv2>>a") == []
    e.presence("actif", "1, 1", 1)
    assert envoyes("activewindow>>firefox,Chat - YouTube — Mozilla Firefox", "activewindowv2>>a") == [("YouTubeFocusedStarted", None), ("AppCategoryChanged", "media")]
    assert envoyes("activewindow>>mochi,Mochi", "activewindowv2>>b") == []
    assert envoyes("activewindow>>org.gnome.Nautilus,Images", "activewindowv2>>c") == [
        ("FileBrowsingStarted", None), ("YouTubeFocusedStopped", None), ("AppCategoryChanged", "unknown"), ("AppFocusChanged", "unknown")]
    assert envoyes("activewindow>>,", "activewindowv2>>") == [("FileBrowsingStopped", None)]
    assert envoyes("custom>>mochi-touche", "custom>>autre") == [("Pulse", None)]
    # Absence : une bulle (actif puis calme, curseur immobile) ne la retarde pas ; le curseur ou une touche y met fin
    recus.clear()
    e.presence("calme", "2, 2", 100)
    e.presence("actif", "2, 2", 160)
    e.verifier_absence(230)
    assert recus == []
    e.presence("calme", "2, 2", 162)
    e.verifier_absence(219)
    assert recus == []
    e.verifier_absence(220)
    e.presence("actif", "2, 2", 230)
    e.presence("calme", "2, 2", 232)
    assert recus == [("UserIdle", None)]
    e.presence("actif", "3, 2", 240)
    assert recus == [("UserIdle", None), ("UserActive", None)]
    e.presence("calme", "3, 2", 250)
    e.verifier_absence(370)
    assert envoyes("custom>>mochi-touche") == [("UserActive", None), ("Pulse", None)]


if __name__ == "__main__":
    test() if "--test" in sys.argv else main()
