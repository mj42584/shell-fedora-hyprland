#!/usr/bin/env bash
# Installation de shell-fedora-hyprland sur Fedora + Hyprland.
#
#   git clone https://github.com/mj42584/shell-fedora-hyprland ~/.config/quickshell/shell-fedora-hyprland
#   ~/.config/quickshell/shell-fedora-hyprland/install.sh
#
# Ce que fait le script (chaque étape peut être relancée sans risque) :
#   1. installe Hyprland et kitty s'il n'y a pas Hyprland (dépôt COPR lionheartp/Hyprland), puis les paquets avec dnf (demande sudo) ;
#   2. met le shell dans ~/.config/quickshell/shell-fedora-hyprland (lien vers ce dossier s'il est ailleurs) ;
#   3. branche matugen, crée le dossier des fonds d'écran avec la lune s'il manque ;
#   4. prépare Papirus pour les dossiers à la couleur d'accent (copie perso, sans sudo) ;
#      ajoute les couleurs du shell à la fin de ~/.config/kitty/kitty.conf (sauvegarde .bak avant), ou le crée s'il manque ;
#      met « Paramètres du shell » et « Mises à jour du shell » dans le lanceur, et la commande shell-maj ;
#   5. Hyprland : sans config, copie celle du dépôt (hyprland/hyprland.lua) ; ajoute à la fin de ~/.config/hypr/hyprland.lua (sauvegarde .bak avant) require("shell-fedora-hyprland"),
#      puis le lancement du shell et ses raccourcis (hyprland/demarrage.lua) si la config ne lance pas déjà le shell ;
#   6. compile le plugin de la vue d'ensemble pour ce Hyprland (outils/vue-ensemble.sh) ;
#   7. installe l'écran de connexion du shell (greeter/installer.sh), si le PC n'en a pas ;
#   8. propose de lancer Hyprland depuis une console texte, ou lance le shell si Hyprland tourne déjà.
# Il ne supprime rien : l'ancien shell (waybar, mako…) se retire à la main, le script dit quoi.
set -euo pipefail

DEPOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# Un clone placé directement dans ~/.config/quickshell garde son nom : c'est celui que prend « qs -c »
if [ "$(dirname "$DEPOT")" = "$(readlink -f "$HOME/.config/quickshell")" ]; then CIBLE="$DEPOT"; else CIBLE="$HOME/.config/quickshell/shell-fedora-hyprland"; fi
QS="qs -c $(basename "$CIBLE")"
CONF="$HOME/.config/shell-fedora-hyprland"
HYPR="$HOME/.config/hypr/hyprland.lua"

etape() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
note()  { printf '   %s\n' "$*"; }

command -v dnf >/dev/null || { echo "dnf introuvable : ce script est fait pour Fedora."; exit 1; }

# Pas dans les dépôts de Fedora : un dépôt COPR (tiers), dnf demande confirmation. Déjà installé, d'où qu'il vienne : on n'y touche pas.
if ! command -v Hyprland >/dev/null; then
  etape "Hyprland"
  sudo dnf install -y dnf5-plugins
  sudo dnf copr enable lionheartp/Hyprland
  sudo dnf install -y hyprland kitty
fi

etape "1. Paquets"
# Modes d'alimentation : tuned-ppd rend le même service sur certaines Fedora, et refuse power-profiles-daemon (dnf n'installerait rien)
PPD=power-profiles-daemon
if rpm -q --whatprovides ppd-service >/dev/null 2>&1; then PPD=; fi
# shellcheck disable=SC2086 # $PPD vide = rien
sudo dnf install -y --skip-unavailable quickshell kitty pipewire pipewire-pulseaudio pipewire-alsa wireplumber \
  NetworkManager NetworkManager-wifi NetworkManager-bluetooth NetworkManager-tui NetworkManager-config-connectivity-fedora bluez upower \
  nm-connection-editor blueman pavucontrol gnome-keyring gnome-keyring-pam xdg-utils qt6-qtwayland \
  $PPD brightnessctl polkit xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
  adwaita-sans-fonts adwaita-mono-fonts papirus-icon-theme adwaita-icon-theme \
  matugen swayidle swaylock gammastep hyprpolkitagent qt6-qtimageformats \
  wl-clipboard qrencode cliphist wtype grim slurp xdg-user-dirs unicode-emoji cldr-emoji-annotation google-noto-color-emoji-fonts \
  wf-recorder libnotify tesseract tesseract-langpack-fra pulseaudio-utils \
  python3 git-core dnf5-plugins zenity qalculate jq
for c in qs matugen swayidle swaylock gammastep brightnessctl cliphist wtype grim wf-recorder wl-copy notify-send qrencode tesseract pactl qalc; do
  command -v "$c" >/dev/null || note "attention : $c introuvable après dnf (paquet absent des dépôts ?)"
done

# Ouvrir un dossier ou une capture : Nautilus (et les clés USB par gvfs) et Loupe, si rien d'autre n'est là pour ça.
# kitty-open se déclare pour les dossiers et les images, et passerait devant eux : il ne compte pas
ouvrir_avec() { # .desktop, paquets, types
  local appli=$1 paquets=$2 t; shift 2
  t=$(gio mime "$1" 2>/dev/null) || true
  case ${t%%$'\n'*} in *kitty-open.desktop) ;; *.desktop) return 0 ;; esac
  # shellcheck disable=SC2086 # plusieurs paquets
  sudo dnf install -y $paquets || return 0
  for t; do gio mime "$t" "$appli" >/dev/null || true; done
}
ouvrir_avec org.gnome.Nautilus.desktop "nautilus gvfs" inode/directory
ouvrir_avec org.gnome.Loupe.desktop loupe image/png image/jpeg image/webp
xdg-user-dirs-update || true   # Images, Vidéos… : les captures y vont

etape "2. Shell"
if [ "$DEPOT" != "$CIBLE" ]; then
  if [ -e "$CIBLE" ] && [ ! -L "$CIBLE" ]; then
    echo "$CIBLE existe déjà et n'est pas un lien : je n'y touche pas."; exit 1
  fi
  mkdir -p "$(dirname "$CIBLE")"
  ln -sfn "$DEPOT" "$CIBLE"
  note "lien $CIBLE -> $DEPOT"
fi
# Ancien nom technique (shell-fedora-niri, jusqu'au 28/12/2026) : réglages, état, caches, kitty, matugen et Hyprland passent au nouveau.
# Le nom du dossier de la config Quickshell (qs -c …) n'est pas touché : il reste celui que l'installation lui a donné
A=shell-fedora-niri
for d in "${XDG_CONFIG_HOME:-$HOME/.config}" "${XDG_STATE_HOME:-$HOME/.local/state}" "${XDG_CACHE_HOME:-$HOME/.cache}" "${XDG_DATA_HOME:-$HOME/.local/share}"; do
  if [ -d "$d/$A" ] && [ ! -L "$d/$A" ]; then
    if [ -e "$d/shell-fedora-hyprland" ]; then note "$d/$A et $d/shell-fedora-hyprland existent tous les deux : l'ancien reste, à trier à la main"
    else mv "$d/$A" "$d/shell-fedora-hyprland"; note "$d/$A renommé en shell-fedora-hyprland"; fi
  fi
done
sed -i "s/\"$A-/\"shell-fedora-hyprland-/g" "${XDG_STATE_HOME:-$HOME/.local/state}/shell-fedora-hyprland/dock.json" 2>/dev/null || true
rm -f "$HOME/.local/share/applications/$A-"*.desktop   # recréés plus bas sous le nouveau nom
K="$HOME/.config/kitty"
[ -f "$K/$A.conf" ] && mv -f "$K/$A.conf" "$K/shell-fedora-hyprland.conf"
grep -q "^include $A.conf" "$K/kitty.conf" 2>/dev/null && sed -i.bak "s/^include $A\.conf/include shell-fedora-hyprland.conf/" "$K/kitty.conf"
grep -q "templates\.$A\]" "$HOME/.config/matugen/config.toml" 2>/dev/null &&
  sed -i.bak "s/templates\.$A\]/templates.shell-fedora-hyprland]/; s#/$A/couleurs\.json#/shell-fedora-hyprland/couleurs.json#" "$HOME/.config/matugen/config.toml"
if grep -qs "require(\"$A\")\|\"$A:\"" "$HYPR"; then
  cp "$HYPR" "$HYPR.bak.$(date +%Y%m%d-%H%M%S)"
  sed -i "s/require(\"$A\")/require(\"shell-fedora-hyprland\")/; s/\"$A:\"/\"shell-fedora-hyprland:\"/; s/^-- $A (ajouté/-- shell-fedora-hyprland (ajouté/" "$HYPR"
  note "$HYPR passe au nouveau nom (sauvegarde .bak à côté)"
fi
[ -L "$(dirname "$HYPR")/$A.lua" ] && rm -f "$(dirname "$HYPR")/$A.lua"
mkdir -p "$CONF"
# Réglages enregistrés quand le shell appelait par défaut Ptyxis et les Paramètres de GNOME : remplacés si ces programmes n'existent pas ici
python3 - "$CONF/config.json" <<'EOF'
import json, os, shutil, sys
try:
    c = json.load(open(sys.argv[1]))
except (OSError, ValueError):
    sys.exit()   # pas encore de réglages : ceux de Config.qml
change = False
for cle, ancien, neuf in (("terminal", ["ptyxis", "--"], ["kitty", "--"]),
                          ("commandeParametresWifi", ["gnome-control-center", "wifi"], ["nm-connection-editor"]),
                          ("commandeParametresBluetooth", ["gnome-control-center", "bluetooth"], ["blueman-manager"]),
                          ("commandeParametresSon", ["gnome-control-center", "sound"], ["pavucontrol"]),
                          ("commandeParametresEnergie", ["gnome-control-center", "power"], [])):
    if c.get(cle) == ancien and not shutil.which(ancien[0]):
        c[cle], change = neuf, True
if change:
    with open(sys.argv[1] + ".tmp", "w") as f:
        json.dump(c, f, ensure_ascii=False, indent=4)
    os.replace(sys.argv[1] + ".tmp", sys.argv[1])
EOF
# Pareil pour le dock, où Ptyxis était épinglé d'office
if ! command -v ptyxis >/dev/null; then sed -i 's/"org\.gnome\.Ptyxis"/"kitty"/' "$HOME/.local/state/shell-fedora-hyprland/dock.json" 2>/dev/null || true; fi

etape "3. Couleurs (matugen) et fond d'écran"
MATU="$HOME/.config/matugen/config.toml"
mkdir -p "$(dirname "$MATU")"
if ! grep -q 'templates.shell-fedora-hyprland' "$MATU" 2>/dev/null; then
  cat >> "$MATU" <<EOF

[templates.shell-fedora-hyprland]
input_path = '$CIBLE/matugen/quickshell.json'
output_path = '$CONF/couleurs.json'
EOF
  note "modèle ajouté à $MATU"
elif ! grep -qF "input_path = '$CIBLE/matugen/quickshell.json'" "$MATU"; then
  # Dossier du shell renommé ou déplacé : un modèle introuvable fait échouer matugen, sans message
  sed -i.bak "/^\[templates\.shell-fedora-hyprland\]/,/^input_path/ s#^input_path.*#input_path = '$CIBLE/matugen/quickshell.json'#" "$MATU"
  note "chemin du modèle remis à jour dans $MATU (copie : config.toml.bak)"
fi
# Le dossier choisi dans les paramètres, s'il y en a un
FONDS=$(python3 -c 'import json, os, sys; print(os.path.expanduser(json.load(open(sys.argv[1]))["dossierFonds"]))' "$CONF/config.json" 2>/dev/null) || FONDS="$HOME/Pictures/Wallpapers"
if [ ! -d "$FONDS" ]; then
  mkdir -p "$FONDS"
  cp "$DEPOT/design/fond-lune.jpg" "$FONDS/lune.jpg"
fi

etape "4. Dossiers Papirus à la couleur d'accent"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/icons"
if [ ! -x "$HOME/.local/bin/papirus-folders" ]; then
  # v1.9.0, par son commit : une étiquette peut être déplacée
  curl -fsSLo "$HOME/.local/bin/papirus-folders" \
    https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/b11466c4411ebe4de99ef24b1bb9d12c2bbacbbe/papirus-folders
  chmod +x "$HOME/.local/bin/papirus-folders"
fi
for t in Papirus Papirus-Dark; do
  [ -d "$HOME/.local/share/icons/$t" ] || cp -a "/usr/share/icons/$t" "$HOME/.local/share/icons/"
done
note "copie perso dans ~/.local/share/icons (refaite par l'assistant de mise à jour quand Papirus change)"

KITTY="$HOME/.config/kitty/kitty.conf"
if [ ! -e "$KITTY" ]; then
  mkdir -p "$(dirname "$KITTY")"
  cat > "$KITTY" <<'EOF'
# Créé par install.sh, à modifier librement
font_family              Adwaita Mono
font_size                12
window_padding_width     16
hide_window_decorations  yes
confirm_os_window_close  0
cursor_shape             beam
cursor_blink_interval    0.5
tab_bar_edge             bottom
tab_bar_margin_width     12
tab_bar_margin_height    4 12
enable_audio_bell        no
scrollback_lines         10000

# Couleurs et onglets du shell, à garder en dernier
include shell-fedora-hyprland.conf
EOF
  note "$KITTY créé"
fi
if [ -f "$KITTY" ] && ! grep -q '^include shell-fedora-hyprland.conf' "$KITTY"; then
  cp "$KITTY" "$KITTY.bak.$(date +%Y%m%d-%H%M%S)"
  printf '\n# Couleurs et onglets du shell (ajouté par install.sh), à garder en dernier\ninclude shell-fedora-hyprland.conf\n' >> "$KITTY"
  note "kitty prend les couleurs du shell (sauvegarde .bak à côté de $KITTY)"
fi

etape "Paramètres et assistant de mise à jour"
ln -sfn "$CIBLE/outils/maj.py" "$HOME/.local/bin/shell-maj"
ln -sfn "$CIBLE/outils/defauts.py" "$HOME/.local/bin/shell-defaut"
mkdir -p "$HOME/.local/share/applications"
lanceur() { # fichier, nom, commentaire, mots-clés, icône, appel IPC
  cat > "$HOME/.local/share/applications/shell-fedora-hyprland-$1.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$2
Name[en]=$7
Comment=$3
Comment[en]=$8
Keywords=$4
Icon=$5
Exec=$QS ipc call $6
EOF
}
lanceur parametres "Paramètres du shell" "Fond d'écran, couleurs, pastille, dock, lanceur, notifications, verrouillage" "settings;wallpaper;theme;" org.gnome.Settings "parametres ouvrir" \
  "Shell settings" "Wallpaper, colors, pill, dock, launcher, notifications, lock screen"
lanceur maj "Mises à jour du shell" "Mettre à jour le shell, Hyprland, Quickshell, matugen et Papirus sans rien casser" "update;maj;hyprland;quickshell;versionlock;" system-software-update "maj ouvrir" \
  "Shell updates" "Update the shell, Hyprland, Quickshell, matugen and Papirus without breaking anything"
note "lanceur : « Paramètres du shell » et « Mises à jour du shell » ; terminal : shell-maj"

etape "5. Hyprland"
# Pas encore de config : celle du dépôt. Une config existante n'est jamais remplacée
if [ ! -e "$HYPR" ] && [ ! -e "$(dirname "$HYPR")/hyprland.conf" ]; then
  mkdir -p "$(dirname "$HYPR")"
  cp "$DEPOT/hyprland/hyprland.lua" "$HYPR"
  note "$HYPR créé : colonnes défilantes, raccourcis comme sous niri (clavier : paramètres du shell, page Langue)"
fi
if [ -f "$HYPR" ]; then
  ln -sfn "$CIBLE/hyprland/shell-fedora-hyprland.lua" "$(dirname "$HYPR")/shell-fedora-hyprland.lua"
  SAUVE="$HYPR.bak.$(date +%Y%m%d-%H%M%S)"
  if ! grep -q 'require("shell-fedora-hyprland")' "$HYPR"; then
    cp "$HYPR" "$SAUVE"
    printf '\n-- shell-fedora-hyprland (ajouté par install.sh) : règles des surfaces du shell\nrequire("shell-fedora-hyprland")\n' >> "$HYPR"
    note "require ajouté à la fin de $HYPR (sauvegarde .bak à côté)"
  fi
  # Tous les .lua du dossier (config découpée), lignes commentées exclues
  if ! grep -RqsP --include='*.lua' '^(?!\s*--).*(qs -c shell-fedora-|"qs")' "$(dirname "$HYPR")"; then
    [ -e "$SAUVE" ] || cp "$HYPR" "$SAUVE"
    sed "s/qs -c shell-fedora-hyprland/$QS/; s#quickshell/shell-fedora-hyprland/#quickshell/$(basename "$CIBLE")/#" "$DEPOT/hyprland/demarrage.lua" >> "$HYPR"
    note "lancement du shell et raccourcis ajoutés à la fin de $HYPR (sauvegarde .bak à côté)"
    note "Super+D, V, Z, L, Alt+Tab, Impr. écran, luminosité et touches média vont au shell, à la place de tes raccourcis sur ces touches"
  fi
  # Lancement direct des installations d'avant la 0.2 : par le gardien, qui relance le shell s'il plante
  if ! grep -Rqs --include='*.lua' 'outils/gardien.sh' "$(dirname "$HYPR")"; then
    DIRECT='^([[:space:]]*)hl\.exec_cmd\((shell|"qs -c shell-fedora-[a-z]+( -d)?")\)'
    if grep -qE "$DIRECT" "$HYPR"; then
      [ -e "$SAUVE" ] || cp "$HYPR" "$SAUVE"
      sed -i -E "s#$DIRECT#\\1hl.exec_cmd(\"~/.config/quickshell/$(basename "$CIBLE")/outils/gardien.sh\")#" "$HYPR"
      note "le shell est relancé s'il plante, dès la prochaine connexion (outils/gardien.sh)"
    else
      note "à faire à la main : dans hyprland.lua, lance le shell par ~/.config/quickshell/$(basename "$CIBLE")/outils/gardien.sh"
    fi
  fi
  # Super+L, arrivé après les autres : ajouté aux installations déjà faites
  if ! grep -Rqs --include='*.lua' 'verrou animer' "$(dirname "$HYPR")"; then
    [ -e "$SAUVE" ] || cp "$HYPR" "$SAUVE"
    printf '\n-- shell-fedora-hyprland (ajouté par install.sh) : verrouiller\nhl.unbind("SUPER + L")\nhl.bind("SUPER + L", hl.dsp.exec_cmd("%s ipc call verrou animer"))\n' "$QS" >> "$HYPR"
    note "Super+L verrouille, à la place de ton raccourci sur ces touches s'il y en avait un"
  fi
  # Alt+Tab, pareil : le même morceau que dans demarrage.lua
  if ! grep -Rqs --include='*.lua' 'appli-suivante' "$(dirname "$HYPR")"; then
    [ -e "$SAUVE" ] || cp "$HYPR" "$SAUVE"
    { printf '\n-- shell-fedora-hyprland (ajouté par install.sh)\ndo\n'
      sed -n '/Sélecteur de tâches (début)/,/Sélecteur de tâches (fin)/p' "$DEPOT/hyprland/demarrage.lua"
      echo end; } >> "$HYPR"
    note "Alt+Tab ouvre le sélecteur de tâches, à la place de ton raccourci sur ces touches s'il y en avait un"
  fi
  # Le shell règle lui-même le verrouillage et la veille (paramètres) : l'ancienne ligne swayidle ferait doublon
  # (elle peut tenir sur plusieurs lignes)
  if python3 - "$HYPR" "$SAUVE" <<'EOF'
import os, re, shutil, sys
hypr, sauve = sys.argv[1:]
texte = open(hypr).read()
def commenter(m):
    if not re.search("verrou|inactif", m[0]):
        return m[0]   # un swayidle qui n'a rien à voir avec le shell
    return re.sub(r"(?m)^([ \t]*)", r"\1-- (géré par le shell) ", m[0])
neuf = re.sub(r'(?m)^[ \t]*hl\.exec_cmd\("swayidle (?:.*\n)*?.*"\)[ \t]*$', commenter, texte)
if neuf == texte:
    sys.exit(1)
os.path.exists(sauve) or shutil.copy(hypr, sauve)
open(hypr, "w").write(neuf)
EOF
  then
    note "appel de swayidle mis en commentaire dans $HYPR : verrouillage, écran et veille se règlent dans les paramètres du shell"
  fi
  ANCIENS=$(grep -nE '^[^-]*(waybar|mako|swaync|swayosd|swaybg|swaylock|hyprpaper|hyprlock|hypridle|polkit-mate)' "$HYPR" || true)
  if [ -n "$ANCIENS" ]; then
    echo; echo "   À retirer ou commenter (--) dans $HYPR, l'ancien shell :"
    printf '%s\n' "$ANCIENS" | sed 's/^/     /'
  fi
  # Hyprland recharge à la première écriture et peut manquer les suivantes ; sans effet hors d'une session Hyprland
  hyprctl reload >/dev/null 2>&1 || true
else
  note "$HYPR introuvable : voir docs/hyprland.md"
fi

etape "Vue d'ensemble (Super+O)"
# La version exacte de Hyprland : sinon dnf le mettrait à jour pour suivre ses en-têtes. Un échec ici n'arrête rien
sudo dnf install -y "hyprland-devel-$(rpm -q --qf '%{version}-%{release}' hyprland)" gcc-c++ make git-core || note "attention : hyprland-devel introuvable pour ce Hyprland"
"$DEPOT/outils/vue-ensemble.sh" --compiler || true

etape "Écran de connexion"
# Un autre déjà là (GDM, SDDM…) : seulement signalé. Relancé : met à jour celui du shell. Un échec ici n'arrête rien
if [ -d /etc/greetd/shell-fedora-hyprland ] || [ -d /etc/greetd/shell-fedora-niri ] || [ ! -e /etc/systemd/system/display-manager.service ]; then
  "$CIBLE/greeter/installer.sh" || note "attention : écran de connexion pas installé ; pour réessayer : $CIBLE/greeter/installer.sh"
else
  note "Un écran de connexion existe déjà. Pour prendre celui du shell : $CIBLE/greeter/installer.sh"
fi

etape "Fini"
[ -n "$(gio mime x-scheme-handler/http 2>/dev/null | grep '\.desktop')" ] || note "Aucun navigateur trouvé, par exemple : sudo dnf install firefox"
note "Facultatif, l'ancien shell : sudo dnf remove waybar mako swaync swayosd rofi mate-polkit"
note "fuzzel n'est plus utile pour cliphist : Super+V ouvre le presse-papiers du shell"

# ---- Lancement ----
GARDIEN="$HOME/.config/quickshell/$(basename "$CIBLE")/outils/gardien.sh"
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  # Par Hyprland et non d'ici : le shell ne doit pas s'arrêter avec ce terminal. Déjà lancé : on n'y touche pas
  pgrep -u "$(id -u)" -x 'qs|quickshell' >/dev/null || hyprctl dispatch "hl.dsp.exec_cmd(\"$GARDIEN\")" >/dev/null || true
  note "Déconnecte-toi puis reconnecte-toi pour que tout soit pris en compte"
elif [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}${SSH_CONNECTION:-}" ] || [ ! -t 0 ]; then
  note "Déconnecte-toi puis choisis Hyprland à la connexion"
else
  # Console texte. kmscon (Fedora 45) n'est pas un vrai terminal virtuel : il doit céder l'écran
  LANCER=(start-hyprland)
  case $(tty) in /dev/tty[0-9]*) ;; *) if command -v kmscon-launch-gui >/dev/null; then LANCER=(kmscon-launch-gui start-hyprland); fi ;; esac
  note "Pour lancer Hyprland et le shell plus tard : ${LANCER[*]}"
  read -rp "   Les lancer maintenant ? [O/n] " REPONSE || REPONSE=n
  case $REPONSE in [nN]*) ;; *) exec "${LANCER[@]}" ;; esac
fi
