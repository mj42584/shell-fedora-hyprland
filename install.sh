#!/usr/bin/env bash
# Installation de shell-fedora-niri sur Fedora + Niri ou Hyprland.
#
#   git clone https://github.com/mj42584/shell-fedora-niri ~/.config/quickshell/shell-fedora-niri
#   ~/.config/quickshell/shell-fedora-niri/install.sh
#
# Ce que fait le script (chaque étape peut être relancée sans risque) :
#   1. installe les paquets avec dnf (demande sudo) ;
#   2. met le shell dans ~/.config/quickshell/shell-fedora-niri (lien vers ce dossier s'il est ailleurs) ;
#   3. branche matugen, crée ~/Pictures/Wallpapers avec le fond de la lune ;
#   4. prépare Papirus pour les dossiers à la couleur d'accent (copie perso, sans sudo) ;
#   5. Niri : ajoute deux lignes include à la fin de ~/.config/niri/config.kdl (sauvegarde .bak avant) ;
#   6. Hyprland : ajoute require("shell-fedora-niri") à la fin de ~/.config/hypr/hyprland.lua (sauvegarde .bak avant).
# Il ne supprime rien : l'ancien shell (waybar, mako…) se retire à la main, le script dit quoi.
set -euo pipefail

DEPOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CIBLE="$HOME/.config/quickshell/shell-fedora-niri"
CONF="$HOME/.config/shell-fedora-niri"
NIRI="$HOME/.config/niri/config.kdl"
HYPR="$HOME/.config/hypr/hyprland.lua"

etape() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
note()  { printf '   %s\n' "$*"; }

command -v dnf >/dev/null || { echo "dnf introuvable : ce script est fait pour Fedora."; exit 1; }

etape "1. Paquets"
sudo dnf install -y --skip-unavailable quickshell pipewire wireplumber NetworkManager bluez upower \
  power-profiles-daemon brightnessctl polkit xdg-desktop-portal-gnome \
  adwaita-sans-fonts adwaita-mono-fonts papirus-icon-theme adwaita-icon-theme \
  matugen swayidle gammastep python3-gobject qt6-qtimageformats \
  wl-clipboard cliphist wtype grim slurp xdg-user-dirs unicode-emoji cldr-emoji-annotation google-noto-color-emoji-fonts \
  wf-recorder libnotify tesseract tesseract-langpack-fra pulseaudio-utils
for c in qs matugen swayidle gammastep brightnessctl cliphist wtype grim wf-recorder wl-copy notify-send tesseract pactl; do
  command -v "$c" >/dev/null || note "attention : $c introuvable après dnf (paquet absent des dépôts ?)"
done

etape "2. Shell"
if [ "$DEPOT" != "$CIBLE" ]; then
  if [ -e "$CIBLE" ] && [ ! -L "$CIBLE" ]; then
    echo "$CIBLE existe déjà et n'est pas un lien : je n'y touche pas."; exit 1
  fi
  mkdir -p "$(dirname "$CIBLE")"
  ln -sfn "$DEPOT" "$CIBLE"
  note "lien $CIBLE -> $DEPOT"
fi
mkdir -p "$CONF"
# Niri lit ce fichier dès le premier démarrage ; le shell le réécrit ensuite avec l'accent courant.
[ -f "$CONF/niri-accent.kdl" ] || cat > "$CONF/niri-accent.kdl" <<'EOF'
layout {
    focus-ring {
        active-color "#BB4F4F"
    }
    border {
        active-color "#BB4F4F"
    }
}
EOF

etape "3. Couleurs (matugen) et fond d'écran"
MATU="$HOME/.config/matugen/config.toml"
mkdir -p "$(dirname "$MATU")"
if ! grep -q 'templates.shell-fedora-niri' "$MATU" 2>/dev/null; then
  cat >> "$MATU" <<EOF

[templates.shell-fedora-niri]
input_path = '$CIBLE/matugen/quickshell.json'
output_path = '$CONF/couleurs.json'
EOF
  note "modèle ajouté à $MATU"
fi
mkdir -p "$HOME/Pictures/Wallpapers"
[ -e "$HOME/Pictures/Wallpapers/lune.jpg" ] || cp "$DEPOT/design/fond-lune.jpg" "$HOME/Pictures/Wallpapers/lune.jpg"

etape "4. Dossiers Papirus à la couleur d'accent"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/icons"
if [ ! -x "$HOME/.local/bin/papirus-folders" ]; then
  curl -fsSLo "$HOME/.local/bin/papirus-folders" \
    https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders
  chmod +x "$HOME/.local/bin/papirus-folders"
fi
for t in Papirus Papirus-Dark; do
  [ -d "$HOME/.local/share/icons/$t" ] || cp -a "/usr/share/icons/$t" "$HOME/.local/share/icons/"
done
note "copie perso dans ~/.local/share/icons (à refaire après une mise à jour de papirus-icon-theme)"

etape "5. Niri"
if [ -f "$NIRI" ]; then
  if ! grep -q 'shell-fedora-niri/niri/shell-fedora-niri.kdl' "$NIRI"; then
    cp "$NIRI" "$NIRI.bak.$(date +%Y%m%d-%H%M%S)"
    cat >> "$NIRI" <<'EOF'

// shell-fedora-niri (ajouté par install.sh) : à garder à la fin du fichier
include "../quickshell/shell-fedora-niri/niri/shell-fedora-niri.kdl"
include "../shell-fedora-niri/niri-accent.kdl"
EOF
    note "includes ajoutés à la fin de $NIRI (sauvegarde .bak à côté)"
  fi
  command -v niri >/dev/null && niri validate -c "$NIRI" || true
  ANCIENS=$(grep -nE '^[^/]*(waybar|mako|swaync|swayosd|swaybg|swaylock|polkit-mate|"swayidle"|cliphist)' "$NIRI" | grep -v 'shell-fedora-niri' || true)
  if [ -n "$ANCIENS" ]; then
    echo; echo "   À retirer ou commenter (//) dans $NIRI, l'ancien shell :"
    printf '%s\n' "$ANCIENS" | sed 's/^/     /'
  fi
else
  note "$NIRI introuvable : voir docs/niri.md"
fi

etape "6. Hyprland"
if [ -f "$HYPR" ]; then
  ln -sfn "$CIBLE/hyprland/shell-fedora-niri.lua" "$(dirname "$HYPR")/shell-fedora-niri.lua"
  if ! grep -q 'require("shell-fedora-niri")' "$HYPR"; then
    cp "$HYPR" "$HYPR.bak.$(date +%Y%m%d-%H%M%S)"
    printf '\n-- shell-fedora-niri (ajouté par install.sh) : règles des surfaces du shell\nrequire("shell-fedora-niri")\n' >> "$HYPR"
    note "require ajouté à la fin de $HYPR (sauvegarde .bak à côté)"
  fi
  grep -q 'qs -c shell-fedora-niri\|"qs"' "$HYPR" || note "le shell n'est pas lancé par $HYPR : voir docs/hyprland.md"
  ANCIENS=$(grep -nE '^[^-]*(waybar|mako|swaync|swayosd|swaybg|swaylock|hyprpaper|hyprlock|hypridle|hyprpolkitagent|polkit-mate)' "$HYPR" || true)
  if [ -n "$ANCIENS" ]; then
    echo; echo "   À retirer ou commenter (--) dans $HYPR, l'ancien shell :"
    printf '%s\n' "$ANCIENS" | sed 's/^/     /'
  fi
else
  note "$HYPR introuvable : voir docs/hyprland.md"
fi

etape "Fini"
note "Déconnecte-toi puis reconnecte-toi, ou lance tout de suite : qs -c shell-fedora-niri"
note "Facultatif, l'ancien shell : sudo dnf remove waybar mako swaync swaylock swayosd rofi mate-polkit"
note "fuzzel n'est plus utile pour cliphist : Super+V ouvre le presse-papiers du shell"
