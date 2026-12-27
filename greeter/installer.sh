#!/bin/sh
# Installe le greeter Quickshell pour greetd (demande sudo). Relançable sans risque.
#   greeter/installer.sh           installe ou met à jour
#   greeter/installer.sh --retour  remet tuigreet (la config d'avant est gardée en config.toml.tuigreet)
#
# Le changement prend effet à la prochaine déconnexion ou au prochain démarrage : greetd n'est pas redémarré
# (ce qui fermerait la session en cours).
# Secours si l'écran de connexion ne répond plus : Ctrl+Alt+Retour arrière repasse sur tuigreet ;
# sinon Ctrl+Alt+F2 donne une console texte, puis : sudo /etc/greetd/shell-fedora-hyprland/... --retour
set -eu
depot="$(cd "$(dirname "$0")/.." && pwd)"
cible=/etc/greetd/shell-fedora-hyprland
conf=/etc/greetd/config.toml
moi="${SUDO_USER:-$USER}"

if [ "${1:-}" = "--retour" ]; then
    if [ -f "$conf.tuigreet" ]; then
        sudo cp -f "$conf.tuigreet" "$conf"
        echo "tuigreet rétabli (effet à la prochaine déconnexion)."
    else
        echo "Pas de $conf.tuigreet : rien à rétablir."
    fi
    exit 0
fi

command -v greetd >/dev/null && command -v tuigreet >/dev/null || sudo dnf install -y greetd tuigreet
for c in qs Hyprland hyprctl greetd tuigreet; do
    command -v "$c" >/dev/null || { echo "$c introuvable : installer d'abord le paquet."; exit 1; }
done

echo "== Fichiers du greeter dans $cible"
sudo install -d -m 755 "$cible" "$cible/composants" "$cible/services"
sudo install -m 644 "$depot/greeter/shell.qml" "$depot/greeter/Ecran.qml" "$depot/greeter/Theme.qml" "$depot/greeter/Langue.qml" "$depot/greeter/hyprland.lua" "$cible/"
sudo install -m 755 "$depot/greeter/installer.sh" "$cible/"
# Les scripts lancés par greetd vont dans /usr/local/bin (type SELinux bin_t) :
# greetd (domaine xdm_t) peut lire /etc/greetd mais pas y exécuter quoi que ce soit.
sudo install -m 755 "$depot/greeter/lancer.sh" /usr/local/bin/shell-fedora-hyprland-greeter
sudo install -m 755 "$depot/greeter/greeter.sh" /usr/local/bin/shell-fedora-hyprland-greeter-session
sudo rm -f "$cible/lancer.sh" "$cible/greeter.sh" "$cible/niri.kdl"
sudo restorecon /usr/local/bin/shell-fedora-hyprland-greeter /usr/local/bin/shell-fedora-hyprland-greeter-session
# Tous les composants, comme l'essai (outils/essai-greeter.sh) : avec une liste écrite à la main, un composant oublié
# empêche l'écran de se charger, et on retombe sur tuigreet
sudo install -m 644 "$depot"/composants/*.qml "$cible/composants/"
sudo install -m 644 "$depot"/greeter/services/*.qml "$cible/services/"
# Dossier du thème : écrit par le shell (outils/greeter-sync.sh), lu par l'utilisateur greetd
sudo install -d -m 755 -o "$moi" -g "$(id -gn "$moi")" "$cible/theme"
sudo restorecon -R "$cible" 2>/dev/null || true

# Ancien nom (shell-fedora-niri, jusqu'au 28/12/2026) : le dernier utilisateur connecté est gardé
etat=$(getent passwd greetd | cut -d: -f6)
if [ -n "$etat" ] && sudo test -f "$etat/shell-fedora-niri.json" && ! sudo test -e "$etat/shell-fedora-hyprland.json"; then
    sudo mv "$etat/shell-fedora-niri.json" "$etat/shell-fedora-hyprland.json"
fi

echo "== Thème (accent, fond d'écran)"
sudo -u "$moi" GREETER_THEME="$cible/theme" "$depot/outils/greeter-sync.sh"

echo "== greetd"
[ -f "$conf.tuigreet" ] || sudo cp -p "$conf" "$conf.tuigreet"
# Si le greeter ne peut même pas démarrer, sh passe directement à tuigreet
commande="/bin/sh -c '/usr/local/bin/shell-fedora-hyprland-greeter || exec tuigreet --time --remember --remember-session --cmd start-hyprland'"
sudo sed -i "/^\[default_session\]/,/^\[/ s#^command = .*#command = \"$commande\"#" "$conf"
echo "branché (ancienne config : $conf.tuigreet)."
grep '^command' "$conf"
# Ancien nom : ses fichiers ne servent plus, maintenant que greetd lance ceux-ci
sudo rm -rf /etc/greetd/shell-fedora-niri /usr/local/bin/shell-fedora-niri-greeter /usr/local/bin/shell-fedora-niri-greeter-session
# Aucun écran de connexion jusqu'ici (Fedora minimale) : greetd au prochain démarrage. Un autre (GDM, SDDM…) reste en place
if [ ! -e /etc/systemd/system/display-manager.service ]; then
    sudo systemctl enable greetd
    sudo systemctl set-default graphical.target
elif ! systemctl -q is-enabled greetd; then
    echo "Un autre écran de connexion est actif. Pour prendre celui-ci : sudo systemctl enable --force greetd"
fi
echo
echo "Fait. L'écran de connexion change à la prochaine déconnexion ou au prochain démarrage."
echo "Secours : Ctrl+Alt+Retour arrière (retour à tuigreet), ou $cible/installer.sh --retour depuis une console (Ctrl+Alt+F2)."
