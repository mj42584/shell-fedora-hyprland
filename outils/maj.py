#!/usr/bin/env python3
"""Mises à jour du shell et de ses briques, sans le casser.

  shell-maj                         ce qui est disponible, et l'avis sur chaque version
  shell-maj installer [BRIQUE…]     installe (sans argument : seulement ce qui est testé avec le shell)
  shell-maj installer --forcer …    garde tout, même si un test échoue
  shell-maj retour [POINT]          revient avant la dernière mise à jour (ou avant POINT)
  shell-maj bloquer | debloquer     « sudo dnf upgrade » ne touche plus aux briques (dnf versionlock)

Briques : shell, quickshell, hyprland, matugen, papirus (outils/briques.json).
La fenêtre « Mises à jour » (services/Maj.qml) lance ces mêmes commandes et lit l'état dans
~/.local/state/shell-fedora-hyprland/maj.json. Ce programme vit à part de qs : il le relance, et le répare s'il ne démarre plus.
"""
import datetime
import fcntl
import functools
import glob
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import tomllib

DEPOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
NOM = "shell-fedora-hyprland"
HOME = os.path.expanduser("~")
CONFIG = os.path.join(os.environ.get("XDG_CONFIG_HOME") or HOME + "/.config", NOM)
ETAT = os.path.join(os.environ.get("XDG_STATE_HOME") or HOME + "/.local/state", NOM)
ICONES = os.path.join(os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share", "icons")
FICHIER = os.path.join(ETAT, "maj.json")
PAQUETS = os.path.join(ETAT, "paquets")  # anciennes versions, pour revenir en arrière même sans réseau
VERROUS = "/etc/dnf/versionlock.toml"
# Les verrous de dnf sont des « excludes » : cette option passe outre pour une seule commande, sans jamais les retirer
SANS_VERROU = "--setopt=disable_excludes=*"
KOJI = "https://kojipkgs.fedoraproject.org/packages"
# Commande ou dossier dont le paquet est la brique : le nom change selon le dépôt (quickshell, quickshell-git…)
FICHIERS = {"quickshell": "qs", "hyprland": "Hyprland", "matugen": "matugen", "papirus": "/usr/share/icons/Papirus/index.theme"}
ORDRE = ["quickshell", "shell", "papirus", "hyprland", "matugen"]
MAX_POINTS = 5


class Erreur(Exception):
    pass


def lancer(*cmd, delai=600, **options):
    """(code, sortie et erreurs) ; un programme absent ou trop long est un échec comme un autre."""
    options.setdefault("env", {**os.environ, "LC_ALL": "C.UTF-8", "GIT_TERMINAL_PROMPT": "0"})
    try:
        r = subprocess.run(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=delai, **options)
        return r.returncode, r.stdout.strip()
    except (OSError, subprocess.TimeoutExpired) as e:
        return 127, str(e)


def textes():
    """Traductions de la langue du shell (SHELL_LANGUE, donnée par services/Maj.qml) ; sans elle, dans un terminal : le français."""
    langue, tout = os.environ.get("SHELL_LANGUE", "fr"), {}
    if langue.split("_")[0] == "fr":
        return tout
    for code in ("en", langue.split("_")[0], langue):
        try:
            with open(os.path.join(DEPOT, "traductions", os.path.basename(code) + ".json"), encoding="utf-8") as f:
                tout.update({cle: t for cle, t in json.load(f).items() if t})
        except (OSError, ValueError, AttributeError):
            pass
    return tout


TEXTES = textes()


def tr(texte, *valeurs):
    """Comme Langue.tr dans le shell : %1, %2… sont remplacés par les valeurs."""
    return re.sub(r"%(\d)", lambda m: str(valeurs[int(m[1]) - 1]) if 0 < int(m[1]) <= len(valeurs) else m[0], TEXTES.get(texte, texte))


def git(*args, **options):
    return lancer("git", "-C", DEPOT, *args, **options)


# ---- État (lu par la fenêtre) ----
def lire_etat():
    try:
        with open(FICHIER) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def ecrire_etat(etat):
    os.makedirs(ETAT, exist_ok=True)
    with open(FICHIER + ".tmp", "w") as f:
        json.dump(etat, f, ensure_ascii=False, indent=1)
    os.replace(FICHIER + ".tmp", FICHIER)


# ---- Administrateur : un seul mot de passe par mise à jour ----
class Racine:
    """Un bash en administrateur qui n'accepte que quatre ordres, lus sur son entrée."""
    SCRIPT = r"""
set -u
while read -r ordre args; do
    set -f; set -- $args; set +f
    case $ordre in
        bloquer)   dnf -q versionlock delete "$@" >/dev/null 2>&1; dnf -q versionlock add "$@" ;;
        debloquer) dnf -q versionlock delete "$@" ;;
        installer) dnf -y upgrade --setopt='disable_excludes=*' "$@" ;;
        remettre)  rpm -U --oldpackage --replacepkgs "$@" ;;
        *) false ;;
    esac </dev/null 2>&1
    echo "@@FIN $?"
done
"""
    processus = None
    refuse = False

    def __call__(self, ordre, *args):
        if self.refuse:  # ne pas redemander pour chaque brique
            raise Erreur(tr("Mot de passe administrateur refusé ou annulé."))
        if any(re.search(r"\s", a) for a in args):
            return 1, "nom avec une espace : " + " ".join(args)
        if not self.processus:
            # Dans un terminal (secours sur un TTY) : sudo ; sinon la fenêtre de mot de passe de hyprpolkitagent
            eleve = [] if os.geteuid() == 0 else ["sudo"] if sys.stdin.isatty() else ["pkexec"]
            self.processus = subprocess.Popen(eleve + ["/usr/bin/bash", "-c", self.SCRIPT], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True,
                                              env={**os.environ, "LC_ALL": "C.UTF-8"})
        sortie = []
        try:
            print(ordre, *args, file=self.processus.stdin, flush=True)
            for ligne in self.processus.stdout:
                if ligne.startswith("@@FIN "):
                    return int(ligne.split()[1]), "".join(sortie).strip()
                sortie.append(ligne)
        except BrokenPipeError:
            pass
        self.processus = None
        self.refuse = True
        raise Erreur(tr("Mot de passe administrateur refusé ou annulé."))


racine = Racine()


# ---- Briques ----
def paquet(brique):
    """Nom du paquet installé, ou None (absent, ou installé autrement que par dnf)."""
    fichier = FICHIERS[brique]
    chemin = fichier if fichier.startswith("/") else shutil.which(fichier)
    if not chemin:
        return None
    code, nom = lancer("rpm", "-qf", "--qf", "%{NAME}\n", os.path.realpath(chemin))
    return nom.split("\n")[0] if code == 0 else None


def version(nom):
    code, v = lancer("rpm", "-q", "--qf", "%{VERSION}-%{RELEASE}\n", nom)
    return v.split("\n")[0] if code == 0 else ""


def courte(v):
    return v.rsplit("-", 1)[0]


def cle(v):
    return [int(x) for x in re.findall(r"\d+", v)]


def juger(regle, v, echec=None):
    """« teste », « inconnu » ou « casse » pour une version (sans la révision du paquet)."""
    if echec == v or (regle.get("casse") and cle(v) >= cle(regle["casse"])):
        return "casse"
    return "teste" if any(t == "*" or v == t or v.startswith(t + ".") for t in regle["teste"]) else "inconnu"


def regles():
    with open(os.path.join(DEPOT, "outils/briques.json")) as f:
        return {k: v for k, v in json.load(f).items() if k != "_"}


def noms_bloques():
    try:
        with open(VERROUS, "rb") as f:
            return {p.get("name") for p in tomllib.load(f).get("packages", [])}
    except (OSError, ValueError):
        return set()


def etiquette(ref):
    """« 0.1.2 », ou « 0.1.2+14 » quand il y a 14 changements depuis cette étiquette."""
    return re.sub(r"-(\d+)-g[0-9a-f]+$", r"+\1", git("describe", "--tags", "--always", ref)[1]).lstrip("v")


def etat_shell():
    """(version, version disponible ou "", nombre de changements)"""
    code, branche = git("rev-parse", "--abbrev-ref", "@{u}")
    ici = etiquette("HEAD")
    if code:
        return ici, "", 0  # branche de travail sans suivi : à mettre à jour à la main
    code, n = git("rev-list", "--count", "HEAD..@{u}")
    if code or n == "0":
        return ici, "", 0
    return ici, etiquette("@{u}"), int(n)


def vue_a_recompiler():
    """La vue d'ensemble est un greffon compilé pour une version précise de Hyprland : absente après une mise à jour."""
    if not (shutil.which("hyprpm") and shutil.which("hyprctl")):
        return False
    code, liste = lancer("hyprpm", "list", delai=10)
    if code or "scrolloverview" not in liste.replace("-", "").lower():
        return False
    code, charges = lancer("hyprctl", "plugin", "list", delai=5)
    return code == 0 and "scrolloverview" not in charges.replace("-", "").lower()


def verifier(etat, reseau=True):
    erreurs = []
    if reseau:
        if git("remote")[1] and git("fetch", "--quiet", delai=60)[0]:
            erreurs.append(tr("GitHub injoignable"))
    briques, echecs = [], etat.get("echecs", {})
    ici, dispo, n = etat_shell()
    briques.append({"id": "shell", "nom": "Shell", "installe": ici, "dispo": dispo, "avis": juger({"teste": ["*"]}, dispo, echecs.get("shell")),
                    "dit": tr("%1 changements. Il sera relancé complètement.", n) if n > 1 else tr("1 changement. Il sera relancé complètement.")})
    noms = {b: p for b in FICHIERS if (p := paquet(b))}
    nouvelles = {}
    if noms:
        code, sortie = lancer("dnf", "-q", *(["--refresh"] if reseau else []), "repoquery", "--upgrades", "--latest-limit=1", SANS_VERROU,
                              "--qf", "%{name} %{version}-%{release}\n", *noms.values())
        if code:
            erreurs.append(tr("dépôts de Fedora injoignables"))
        nouvelles = dict(l.split() for l in sortie.splitlines() if len(l.split()) == 2 and l.split()[0] in noms.values())
    for b, regle in regles().items():
        if b not in noms:
            continue
        dispo = nouvelles.get(noms[b], "")
        briques.append({"id": b, "nom": tr(regle["nom"]), "paquet": noms[b], "installe": courte(version(noms[b])), "dispo": courte(dispo),
                        "avis": juger(regle, courte(dispo), echecs.get(b)), "dit": tr("A échoué aux tests ici.") if dispo and echecs.get(b) == courte(dispo) else tr(regle["dit"])})
    bloques = noms_bloques()
    avant = {b["id"]: b["dispo"] for b in etat.get("briques", [])}
    etat.update(briques=briques, bloque=bool(noms) and set(noms.values()) <= bloques, erreur=", ".join(erreurs),
                recompiler=vue_a_recompiler(), nouvelles=[b["id"] for b in briques if b["dispo"] and b["dispo"] != avant.get(b["id"])])
    if reseau and not erreurs:
        etat["verifie"] = int(time.time())
    return etat


# ---- Retour en arrière : garder les anciens paquets avant de les remplacer ----
def telecharger_ancien(nevra):
    """Le paquet exactement tel qu'il est installé : dépôts, sinon les archives signées de Fedora (Koji)."""
    fichier = os.path.join(PAQUETS, nevra + ".rpm")
    if os.path.exists(fichier):
        return True
    os.makedirs(PAQUETS, exist_ok=True)
    if lancer("dnf", "-q", "download", SANS_VERROU, "--destdir=" + PAQUETS, nevra)[0] == 0 and os.path.exists(fichier):
        return True
    code, infos = lancer("rpm", "-q", "--qf", "%{SOURCERPM}|%{ARCH}|%{RSAHEADER:pgpsig}\n", nevra)
    m = re.match(r"(.+)-([^-]+)-([^-]+)\.src\.rpm\|(\w+)\|.*Key ID \w*(\w{8})", infos)
    if code or not m:
        return False
    source, v, r, arch, signature = m.groups()
    url = f"{os.environ.get('SHELL_MAJ_KOJI', KOJI)}/{source}/{v}/{r}/data/signed/{signature}/{arch}/{nevra}.rpm"
    if lancer("curl", "-fsSLo", fichier + ".part", url)[0]:
        return False
    os.replace(fichier + ".part", fichier)
    return True


def remplaces(nom):
    """Paquets que dnf remplacerait en mettant `nom` à jour (ses dépendances comprises), sans rien installer."""
    with tempfile.TemporaryDirectory(prefix="shell-maj-") as d:
        dossier = os.path.join(d, "essai")
        code, sortie = lancer("dnf", "-y", "upgrade", SANS_VERROU, "--store=" + dossier, nom)
        try:
            with open(os.path.join(dossier, "transaction.json")) as f:
                rpms = json.load(f)["rpms"]
        except (OSError, ValueError, KeyError):
            raise Erreur(tr("dnf ne peut pas mettre %1 à jour : %2", nom, sortie[-300:] if code else tr("rien à faire")))
        # Sans l'époque (« 1: ») : le nom du fichier ne la porte pas
        return [re.sub(r"-\d+:", "-", p["nevra"]) for p in rpms if p["action"] in ("Replaced", "Remove", "Obsoleted")]


# ---- Tests ----
def env_session():
    """Depuis un TTY (Ctrl+Alt+F3), la session graphique n'est pas dans l'environnement."""
    env = dict(os.environ)
    dossier = env.setdefault("XDG_RUNTIME_DIR", "/run/user/%d" % os.getuid())
    if not env.get("WAYLAND_DISPLAY"):
        prises = sorted(p for p in glob.glob(dossier + "/wayland-*") if not p.endswith(".lock"))
        if not prises:
            raise Erreur(tr("Aucune session graphique ouverte."))
        env["WAYLAND_DISPLAY"] = os.path.basename(prises[0])
    if not env.get("HYPRLAND_INSTANCE_SIGNATURE"):
        sessions = sorted(glob.glob(dossier + "/hypr/*"), key=os.path.getmtime)
        if sessions:
            env["HYPRLAND_INSTANCE_SIGNATURE"] = os.path.basename(sessions[-1])
    return env


def processus_shell():
    """Les qs du shell en marche. Lus dans leur dossier d'exécution : `qs list` et `qs kill` de la 0.3 ne voient pas un shell lancé en 0.2."""
    base = (os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid()) + "/quickshell"
    pids = []
    for lien in glob.glob(base + "/by-pid/*"):
        pid = os.path.basename(lien)
        try:
            vivant = "quickshell" in os.readlink("/proc/%s/exe" % pid)  # un ancien numéro peut avoir été repris par un autre programme
        except OSError:
            continue
        if vivant and os.path.lexists(os.path.join(base, "by-shell", NOM, os.path.basename(os.path.realpath(lien)))):
            pids.append(int(pid))
    return pids


@functools.cache
def config_qs():
    """Options qui désignent ce shell pour qs. Le nom du dossier est libre (shell-fedora-hyprland, mon-shell…) :
    celui du shell en marche, donc celui des raccourcis de Hyprland, sinon celui du dossier. À lire avant d'arrêter le shell."""
    for p in processus_shell():
        try:
            with open("/proc/%d/cmdline" % p) as f:
                args = f.read().split("\0")
        except OSError:
            continue  # parti entre-temps
        for option in ("-c", "-p"):
            if option in args[:-1]:
                return [option, args[args.index(option) + 1]]
    for chemin in sorted(glob.glob(os.path.dirname(CONFIG) + "/quickshell/*")):
        if os.path.realpath(chemin) == DEPOT:
            return ["-c", os.path.basename(chemin)]
    return ["-p", DEPOT]


def arreter_gardien():
    """outils/gardien.sh relancerait le shell qu'on arrête."""
    try:
        with open((os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid()) + "/shell-fedora-hyprland-gardien.pid") as f:
            pid = int(f.read())
        with open("/proc/%d/cmdline" % pid) as f:
            if "gardien.sh" in f.read():
                os.kill(pid, signal.SIGTERM)
    except (OSError, ValueError):
        pass  # pas de gardien


def arreter_shell():
    """Aussi avant de changer ses fichiers : qs les rechargerait à chaud, et l'arrêter pendant ce temps le fait planter.
    SIGTERM plutôt que `qs kill`, qui peut rester bloqué en quittant et garder la main sur les raccourcis."""
    qs, pids = config_qs(), processus_shell()
    # Écran verrouillé : tuer qs laisserait la session bloquée sur un écran noir. On attend le déverrouillage.
    # Par le programme du shell en marche : celui qui vient d'être installé ne saurait peut-être pas lui parler.
    while any(lancer("/proc/%d/exe" % p, *qs, "ipc", "call", "verrou", "etat", delai=5)[1] == "verrouille" for p in pids):
        time.sleep(2)
    arreter_gardien()
    # Ses commandes suivies (anti-veille, nmcli monitor…) ne s'arrêtent pas avec lui
    enfants = []
    for liste in (f for p in pids for f in glob.glob("/proc/%d/task/*/children" % p)):
        try:
            with open(liste) as f:
                enfants += map(int, f.read().split())
        except OSError:
            pass  # parti entre-temps
    for signal_ in (signal.SIGTERM, signal.SIGKILL):
        for p in processus_shell() + enfants:
            try:
                os.kill(p, signal_)
            except ProcessLookupError:
                pass  # parti entre-temps
        enfants = []
        for _ in range(12):
            if not processus_shell():
                return
            time.sleep(0.25)


def tester_shell():
    """Relance qs en entier (le rechargement à chaud ignore les nouveaux modules), puis attend son interface : 20 s au plus."""
    env = env_session()
    arreter_shell()
    # Sortie à part : qs garde la main sur ses descripteurs, un tube bloquerait ici
    # Un retour en arrière peut rendre un shell d'avant le gardien (0.1)
    gardien = DEPOT + "/outils/gardien.sh"
    commande = [gardien, *config_qs()] if os.path.exists(gardien) else ["qs", *config_qs(), "-d"]
    subprocess.Popen(commande, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    fin = time.time() + 20
    while time.time() < fin:
        # « lanceur » est dans Interface.qml, chargé après le fond : sa présence prouve que toute l'interface a chargé
        code, cibles = lancer("qs", *config_qs(), "ipc", "show", delai=5)
        if code == 0 and re.search(r"^target lanceur$", cibles, re.M):
            return True
        time.sleep(0.5)
    return False


def tester_couleurs():
    """Relance la commande de couleurs sur le fond actuel : c'est ce qui avait cassé avec matugen 4.2."""
    try:
        with open(CONFIG + "/config.json") as f:
            conf = json.load(f)
    except (OSError, ValueError):
        conf = {}
    commande = conf.get("commandeCouleurs", ["matugen", "image", "--source-color-index", "0"])
    if not commande:
        return True
    fond, couleurs = conf.get("fondEcran") or DEPOT + "/design/fond-lune.jpg", CONFIG + "/couleurs.json"
    avant = os.stat(couleurs).st_mtime_ns if os.path.exists(couleurs) else 0
    if lancer(*commande, fond, delai=60)[0]:
        return False
    try:
        with open(couleurs) as f:
            c = json.load(f)
        return os.stat(couleurs).st_mtime_ns != avant and all(re.fullmatch(r"#[0-9a-fA-F]{6,8}", x) for x in (c["accent"], c["sombre"]["panneau"], c["clair"]["panneau"]))
    except (OSError, ValueError, KeyError, TypeError):
        return False


def tester_hyprland():
    """La config est relue par le Hyprland installé, sans quitter la session."""
    return lancer("Hyprland", "--verify-config", delai=30)[0] == 0


TESTS = {"shell": (tr("Interface du shell"), tester_shell), "matugen": (tr("Couleurs"), tester_couleurs), "hyprland": (tr("Config de Hyprland"), tester_hyprland)}
TEST_DE = {"shell": "shell", "quickshell": "shell", "matugen": "matugen", "hyprland": "hyprland"}


# ---- Installer ----
class Course:
    """Une mise à jour en cours, écrite à chaque pas pour que la fenêtre la suive (même après un redémarrage de qs)."""
    def __init__(self, etat, briques, forcer):
        self.etat, self.forcer, self.rate = etat, forcer, set()
        self.par_id = {b["id"]: b for b in briques}
        self.point = {"id": int(time.time()), "dit": "", "commit": "", "paquets": {}}
        etapes = [{"id": "point", "nom": tr("Point de retour"), "dit": tr("Versions actuelles gardées de côté")}]
        etapes += [{"id": b["id"], "nom": f"{b['nom']} {b['dispo']}", "dit": f"{b['installe']} → {b['dispo']}"} for b in briques]
        etapes += [{"id": "tests", "nom": tr("Tester le shell"), "dit": ", ".join(t[0] for t in TESTS.values())}]
        etat["course"] = {"etapes": [{**e, "etat": "attente"} for e in etapes], "tests": [], "fini": False, "forcer": forcer, "erreur": ""}

    def pas(self, ident, etat, dit=None):
        for e in self.etat["course"]["etapes"]:
            if e["id"] == ident:
                e["etat"] = etat
                if dit:
                    e["dit"] = dit
                print(f"[{etat}] {e['nom']} : {e['dit']}", flush=True)
        ecrire_etat(self.etat)

    def preparer(self):
        """Garde les anciennes versions. Une brique sans retour possible n'est pas installée, sauf si on force."""
        self.pas("point", "encours")
        # Un test qui échoue déjà avant ne dirait rien des nouvelles versions : on le saute
        self.essais = {i: t for i, t in TESTS.items() if i == "shell" or t[1]()}
        if "shell" in self.par_id:
            if git("status", "--porcelain", "--untracked-files=no")[1]:
                self.refuser("shell", tr("Fichiers du shell modifiés à la main : enregistre-les dans Git d’abord."))
            else:
                self.point["commit"] = git("rev-parse", "HEAD")[1]
        for ident, b in list(self.par_id.items()):
            if ident == "shell":
                continue
            try:
                anciens = remplaces(b["paquet"])
            except Erreur as e:
                self.refuser(ident, str(e))
                continue
            perdus = [p for p in anciens if not telecharger_ancien(p)]
            if perdus and not self.forcer:
                self.refuser(ident, tr("Pas installé : ancienne version introuvable, le retour en arrière serait impossible."))
                continue
            self.point["paquets"][ident] = [p for p in anciens if p not in perdus]
        if not self.par_id:
            self.pas("point", "fait")
            return
        self.point["dit"] = tr("Avant %1", ", ".join(f"{b['nom']} {b['dispo']}" for b in self.par_id.values()))
        points = [self.point] + self.etat.get("points", [])
        self.etat["points"] = points[:MAX_POINTS]
        gardes = {p + ".rpm" for pt in self.etat["points"] for l in pt["paquets"].values() for p in l}
        for f in os.listdir(PAQUETS) if os.path.isdir(PAQUETS) else []:
            if f not in gardes:
                os.remove(os.path.join(PAQUETS, f))
        self.pas("point", "fait")

    def refuser(self, ident, dit):
        self.par_id.pop(ident)
        self.pas(ident, "echec", dit)

    def installer(self, ident):
        b = self.par_id[ident]
        self.pas(ident, "encours")
        if ident == "shell":
            arreter_shell()
            code, sortie = git("merge", "--ff-only", "--quiet", "@{u}")
        else:
            try:
                code, sortie = racine("installer", b["paquet"])
            except Erreur as e:
                self.refuser(ident, str(e))
                return False
            if code == 0 and courte(version(b["paquet"])) != b["dispo"]:
                code, sortie = 1, tr("dnf ne l’a pas installé")
            if code == 0 and self.etat["bloque"]:
                racine("bloquer", b["paquet"])  # le verrou suit la nouvelle version
        if code:
            print(sortie, file=sys.stderr)
            self.refuser(ident, tr("Installation impossible : %1", sortie.strip().split("\n")[-1][:160]))
            return False
        if ident == "papirus":
            refaire_papirus()
        return True

    def retirer(self, ident):
        """Remet une brique comme avant et retient que cette version échoue ici."""
        b = self.par_id.pop(ident)
        self.etat.setdefault("echecs", {})[ident] = b["dispo"]
        ok = revenir(self.etat, {"commit": self.point["commit"] if ident == "shell" else "", "paquets": {ident: self.point["paquets"].get(ident, [])}})
        self.pas(ident, "retire", tr("%1 échoue aux tests. Remis en %2.", b["dispo"], b["installe"]) if ok else tr("%1 échoue aux tests. Le retour a échoué : « shell-maj retour ».", b["dispo"]))

    def executer(self):
        self.preparer()
        # Shell et Quickshell vont ensemble : une version du shell peut demander la nouvelle de Quickshell
        lots = [[i for i in ORDRE[:2] if i in self.par_id]] + [[i] for i in ORDRE[2:] if i in self.par_id]
        for lot in lots:
            lot = [i for i in lot if self.installer(i)]
            essai = self.essais.get(TEST_DE.get(lot[0]), (None, None))[1] if lot else None
            while lot and essai and not essai():
                if self.forcer:
                    self.rate.update(lot)
                    break
                self.retirer(lot.pop(0))
            for i in lot:
                b = self.par_id[i]
                if i in self.rate:
                    self.etat.setdefault("echecs", {})[i] = b["dispo"]
                else:
                    self.etat.get("echecs", {}).pop(i, None)
                self.pas(i, "echec" if i in self.rate else "fait", tr("Installé, mais son test échoue.") if i in self.rate else self.fait(i, b))
        if not self.par_id:
            self.etat["points"] = [p for p in self.etat.get("points", []) if p is not self.point]  # rien n'a changé
        self.pas("tests", "encours")
        for nom, essai in self.essais.values():
            self.etat["course"]["tests"].append({"nom": nom, "ok": essai()})
            ecrire_etat(self.etat)
        self.pas("tests", "fait" if all(t["ok"] for t in self.etat["course"]["tests"]) else "echec")

    def fait(self, ident, b):
        return {"shell": tr("À jour, relancé complètement"), "papirus": tr("Installé, ta copie est refaite"), "matugen": tr("Couleurs vérifiées sur ton fond d’écran"),
                "hyprland": tr("Config vérifiée. Actif à la prochaine connexion."), "quickshell": tr("Installé, shell relancé")}[ident]


def refaire_papirus():
    """Copie perso (couleur des dossiers) : recopiée par-dessus, rien n'est supprimé ; le shell remet la couleur au démarrage."""
    for t in ("Papirus", "Papirus-Dark"):
        if os.path.isdir(os.path.join(ICONES, t)):
            lancer("cp", "-a", "--remove-destination", "/usr/share/icons/" + t, ICONES + "/")
    teinte = os.path.expanduser("~/.cache/shell-fedora-hyprland/dossiers")
    if os.path.exists(teinte):
        os.remove(teinte)


def revenir(etat, point):
    ok = True
    if point["commit"] and point["commit"] != git("rev-parse", "HEAD")[1]:
        arreter_shell()
        # --keep refuse d'écraser un fichier modifié ; un commit local ne serait que déplacé, jamais publié : on refuse aussi
        if git("merge-base", "--is-ancestor", "HEAD", "@{u}")[0] or git("reset", "--keep", point["commit"])[0]:
            ok = False
            print("Shell : des changements locaux empêchent le retour.", file=sys.stderr)
    anciens = {}
    for liste in point["paquets"].values():
        for nevra in liste:
            anciens.setdefault(nevra.rsplit("-", 2)[0], nevra)
    fichiers = [os.path.join(PAQUETS, n + ".rpm") for n in anciens.values()]
    if fichiers:
        code, sortie = racine("remettre", *fichiers)
        if code:
            ok = False
            print(sortie, file=sys.stderr)
        elif etat.get("bloque"):
            racine("bloquer", *[b["paquet"] for b in etat["briques"] if b.get("paquet") in anciens])
        if "papirus" in point["paquets"] and not code:
            refaire_papirus()
    return ok


def cmd_installer(etat, args):
    forcer = "--forcer" in args
    choix = [a for a in args if a != "--forcer"]
    verifier(etat, reseau=False)
    dispo = [b for b in etat["briques"] if b["dispo"]]
    inconnus = set(choix) - {b["id"] for b in dispo}
    if inconnus:
        raise Erreur(tr("Pas de mise à jour pour : %1", ", ".join(sorted(inconnus))))
    briques = [b for b in dispo if (b["id"] in choix if choix else forcer or b["avis"] == "teste")]
    if not briques:
        raise Erreur(tr("Rien à installer."))
    briques.sort(key=lambda b: ORDRE.index(b["id"]))
    course = Course(etat, briques, forcer)
    ecrire_etat(etat)
    try:
        course.executer()
    except Erreur as e:
        etat["course"]["erreur"] = str(e)
        for e in etat["course"]["etapes"]:
            e["etat"] = {"encours": "echec"}.get(e["etat"], e["etat"])
    finally:
        etat["course"]["fini"] = True
        verifier(etat, reseau=False)
        ecrire_etat(etat)
    tests = etat["course"]["tests"]
    if etat["course"]["erreur"]:
        raise Erreur(etat["course"]["erreur"])
    if tests and not tests[0]["ok"] and not sys.stdin.isatty():
        ouvrir_secours()
    return 0 if tests and all(t["ok"] for t in tests) else 1


def ouvrir_secours():
    """Le shell ne s'affiche plus, donc la fenêtre non plus : la question se pose dans un terminal."""
    try:
        with open(CONFIG + "/config.json") as f:
            terminal = json.load(f).get("terminal")
    except (OSError, ValueError):
        terminal = None
    try:
        subprocess.Popen((terminal or ["kitty", "--"]) + [sys.executable, os.path.realpath(__file__), "secours"], start_new_session=True)
    except OSError:
        print(tr("Le shell ne démarre plus. Pour revenir en arrière : Ctrl+Alt+F3, puis « shell-maj retour »."), file=sys.stderr)


def cmd_retour(etat, args):
    points = etat.get("points", [])
    i = next((i for i, p in enumerate(points) if str(p["id"]) == args[0]), None) if args else 0
    if i is None or i >= len(points):
        raise Erreur(tr("Aucun point de retour."))
    # Du plus ancien au plus récent : pour chaque paquet, la version du plus ancien point l'emporte
    paquets = {}
    for p in reversed(points[:i + 1]):
        for ident, liste in p["paquets"].items():
            paquets.setdefault(ident, []).extend(liste)
    commit = next((p["commit"] for p in reversed(points[:i + 1]) if p["commit"]), "")
    etat["course"] = {"etapes": [{"id": "retour", "nom": tr("Revenir en arrière"), "dit": points[i]["dit"], "etat": "encours"}], "tests": [], "fini": False, "forcer": False, "erreur": "", "retour": True}
    ecrire_etat(etat)
    try:
        ok = revenir(etat, {"commit": commit, "paquets": paquets})
        etat["course"]["etapes"][0]["etat"] = "fait" if ok else "echec"
        if ok:
            etat["points"] = points[i + 1:]
        etat["course"]["tests"] = [{"nom": nom, "ok": essai()} for nom, essai in TESTS.values()]
    except Erreur as e:
        etat["course"]["etapes"][0]["etat"] = "echec"
        etat["course"]["erreur"] = str(e)
        ok = False
    finally:
        etat["course"]["fini"] = True
        verifier(etat, reseau=False)
        ecrire_etat(etat)
    print("Versions d’avant remises." if ok else "Le retour a échoué. " + etat["course"]["erreur"])
    return 0 if ok else 1


def cmd_bloquer(etat, bloquer):
    noms = [p for b in FICHIERS if (p := paquet(b))]
    code, sortie = racine("bloquer" if bloquer else "debloquer", *noms)
    etat["bloque"] = set(noms) <= noms_bloques()
    ecrire_etat(etat)
    if code or etat["bloque"] != bloquer:
        raise Erreur(tr("dnf versionlock a échoué (paquet dnf5-plugins absent ?) : %1", sortie[-200:]))
    print(", ".join(noms), "bloqués." if bloquer else "débloqués.")
    return 0


def afficher(etat):
    quand = datetime.datetime.fromtimestamp(etat["verifie"]).strftime("%d/%m à %H:%M") if etat.get("verifie") else "jamais"
    print(f"Vérifié : {quand}{' (' + etat['erreur'] + ')' if etat['erreur'] else ''}. Briques bloquées dans dnf : {'oui' if etat['bloque'] else 'non'}.")
    avis = {"teste": "testé", "inconnu": "pas encore testé", "casse": "casse le shell"}
    for b in etat["briques"]:
        print(f"  {b['id']:<11} {b['installe']:<14}", f"→ {b['dispo']}  {avis[b['avis']]}" if b["dispo"] else "à jour")
    if etat["recompiler"]:
        print("  Vue d’ensemble à recompiler : hyprpm update && hyprpm reload")


def tests_internes():
    r = {"teste": ["0.2", "1.0.3"], "casse": "2"}
    assert [juger(r, v) for v in ("0.2", "0.2.1", "0.20", "0.3.0", "1.0.3", "2.0", "10.1")] == ["teste", "teste", "inconnu", "inconnu", "teste", "casse", "casse"]
    assert juger({"teste": ["*"]}, "20251201") == "teste" and juger({"teste": ["*"]}, "7", "7") == "casse"
    assert "papirus-icon-theme-20251001-1.fc44.noarch".rsplit("-", 2)[0] == "papirus-icon-theme"
    assert set(regles()) == set(FICHIERS) and set(ORDRE) == set(FICHIERS) | {"shell"}
    test_retour()
    print("ok")
    return 0


def test_retour():
    """Installer, échouer, revenir en arrière : avec un faux système (ni dnf, ni rpm, ni git, ni mot de passe)."""
    from unittest import mock
    ordres = []         # ce qui est demandé à l'administrateur et à git
    installe = {}       # paquet : version-révision
    essais = {}         # test : réussit ?
    refus = set()       # ordres qui échouent

    def faux_racine(ordre, *args):
        ordres.append((ordre, *map(os.path.basename, args)))
        if ordre in refus:
            return 1, "refusé"
        for a in args:
            if ordre == "installer":
                installe[a] = "2-1"
            elif ordre == "remettre":
                nom, v, r = os.path.basename(a).removesuffix(".x86_64.rpm").rsplit("-", 2)
                installe[nom] = v + "-" + r
        return 0, ""

    def faux_git(*args, **_):
        ordres.append(("git", args[0], args[-1]))
        return (1, "") if args[0] in refus else (0, "nouveau" if args[0] == "rev-parse" else "")

    def brique(ident):
        return {"id": ident, "nom": ident, "paquet": ident, "installe": "1", "dispo": "2", "avis": "teste"}

    def point(ident, commit, **paquets):
        return {"id": ident, "dit": "", "commit": commit, "paquets": paquets}

    with tempfile.TemporaryDirectory() as d, open(os.devnull, "w") as rien, mock.patch.multiple(
            __name__, ETAT=d, FICHIER=d + "/maj.json", PAQUETS=d + "/paquets", racine=faux_racine, git=faux_git, version=lambda nom: installe[nom],
            verifier=lambda etat, reseau=True: etat, arreter_shell=lambda: ordres.append(("arreter",)), remplaces=lambda nom: [nom + "-1-1.x86_64"],
            telecharger_ancien=lambda nevra: True, ouvrir_secours=lambda: None,
            TESTS={i: (i, functools.partial(lambda i: essais[i](), i)) for i in TESTS}), mock.patch.multiple(sys, stdout=rien, stderr=rien):

        # Tout marche : installé, verrou remis sur la nouvelle version, un point de retour gardé
        installe.update(quickshell="1-1", hyprland="1-1", matugen="1-1")
        essais.update(dict.fromkeys(TESTS, lambda: True))
        etat = {"briques": [brique("quickshell")], "bloque": True}
        assert cmd_installer(etat, []) == 0 and installe["quickshell"] == "2-1"
        assert ordres == [("installer", "quickshell"), ("bloquer", "quickshell")]
        assert etat["points"][0]["paquets"] == {"quickshell": ["quickshell-1-1.x86_64"]}

        # La nouvelle version casse les couleurs : elle seule est retirée, et on s'en souvient
        essais["matugen"] = lambda: installe["matugen"] == "1-1"
        etat = {"briques": [brique("hyprland"), brique("matugen")], "bloque": False}
        assert cmd_installer(etat, []) == 0
        assert installe["matugen"] == "1-1" and installe["hyprland"] == "2-1" and etat["echecs"] == {"matugen": "2"}

        # En forçant, elle reste
        etat = {"briques": [brique("matugen")], "bloque": False}
        assert cmd_installer(etat, ["--forcer"]) == 1 and installe["matugen"] == "2-1" and etat["points"]
        essais["matugen"] = lambda: True

        # Revenir de deux points d'un coup : la version et le commit du plus ancien, le plus vieux point reste
        points = [point(3, "c2", quickshell=["quickshell-1.5-1.x86_64"]), point(2, "c1", quickshell=["quickshell-1-1.x86_64"]), point(1, "c0")]
        etat = {"briques": [brique("quickshell")], "bloque": True, "points": list(points)}
        ordres.clear()
        assert cmd_retour(etat, ["2"]) == 0 and installe["quickshell"] == "1-1" and etat["points"] == points[2:]
        assert ("git", "reset", "c1") in ordres and ordres.index(("arreter",)) < ordres.index(("git", "reset", "c1"))
        assert ordres[-2:] == [("remettre", "quickshell-1-1.x86_64.rpm"), ("bloquer", "quickshell")]

        # Un retour raté le dit, et garde ses points pour réessayer
        for ordre in ("remettre", "reset", "merge-base"):
            refus.add(ordre)
            etat = {"briques": [brique("quickshell")], "bloque": False, "points": list(points)}
            assert cmd_retour(etat, []) == 1 and etat["points"] == points and etat["course"]["etapes"][0]["etat"] == "echec"
            refus.clear()


def main():
    commande, *args = sys.argv[1:] or ["etat"]
    if commande == "--test":
        return tests_internes()
    if commande not in ("etat", "verifier", "installer", "retour", "bloquer", "debloquer", "fermer", "secours"):
        print(__doc__)
        return 2
    os.makedirs(ETAT, exist_ok=True)
    with open(FICHIER + ".verrou", "w") as verrou:
        try:
            fcntl.flock(verrou, fcntl.LOCK_EX | (0 if commande == "secours" else fcntl.LOCK_NB))  # secours : attend la fin de celui qui l'ouvre
        except OSError:
            print("Une mise à jour est déjà en cours.", file=sys.stderr)
            return 1
        os.set_inheritable(verrou.fileno(), False)
        etat = lire_etat()
        try:
            if commande in ("etat", "verifier"):
                verifier(etat)
                if (etat.get("course") or {}).get("fini") is False:
                    etat["course"] = None  # interrompue (PC éteint) : sinon la fenêtre l'attendrait toujours
                ecrire_etat(etat)
                afficher(etat)
                return 0
            if commande == "fermer":
                etat["course"] = None
                ecrire_etat(etat)
                return 0
            if commande == "installer":
                return cmd_installer(etat, args)
            if commande == "secours":
                print(tr("Le shell ne démarre plus depuis la mise à jour."))
                if input(tr("Revenir à la version d’avant ? [O/n] ")).strip().lower() in ("", "o", "oui", "y", "yes"):
                    code = cmd_retour(etat, [])
                    input(tr("Entrée pour fermer."))
                    return code
                return 0
            if commande == "retour":
                return cmd_retour(etat, args)
            return cmd_bloquer(etat, commande == "bloquer")
        except Erreur as e:
            print(e, file=sys.stderr)
            return 1


if __name__ == "__main__":
    sys.exit(main())
