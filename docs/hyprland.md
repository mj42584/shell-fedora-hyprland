# Shell sous Hyprland (`~/.config/hypr/hyprland.lua`)

Le shell tourne sous Hyprland seulement (20 déc. 2026 : Niri n'est plus géré). Il passe par le module natif
`Quickshell.Hyprland` (`services/Hypr.qml`, derrière la façade `services/Compositeur.qml`).
Cible : **Hyprland 0.55 ou plus, config en Lua** (dispatchers `hl.dsp.…`). L'ancien format `hyprland.conf` n'est pas géré.

| | Hyprland |
|---|---|
| Espaces de travail | `Hyprland.workspaces` (espaces spéciaux masqués) |
| Écart de 8 px sous la pastille | `gaps_out` + `border_size` de `hyprland.lua` |
| Bordure à l'accent | `hyprctl eval` au démarrage, au changement d'accent et après chaque rechargement |
| Capture d'écran, Fenêtre | `hyprctl activewindow` + `grim` |
| Se déconnecter | `hl.dsp.exit()` |
| Disposition clavier (verrouillage) | `hyprctl devices` puis l'événement `activelayout` |
| Sélecteur de tâches (Alt+Tab) | raccourcis globaux `hl.dsp.global("shell-fedora-hyprland:…")` (`hyprctl globalshortcuts`) |
| Animations des surfaces du shell | coupées par `hl.layer_rule` (`hyprland/shell-fedora-hyprland.lua`) |
| Mot de passe administrateur | `hyprpolkitagent` (le shell n'a plus d'agent polkit à lui) |
| Écran de connexion | greeter Quickshell dans un Hyprland minimal (`greeter/hyprland.lua`) |

## À mettre dans `hyprland.lua`

Sans aucune config, `install.sh` copie d'abord celle du dépôt, [`hyprland/hyprland.lua`](../hyprland/hyprland.lua) : colonnes défilantes, gestes,
raccourcis comme sous niri, clavier `us` (à changer dans les paramètres du shell, page Langue). Une config existante n'est jamais remplacée ;
pour prendre quand même celle du dépôt : déplacer `~/.config/hypr/hyprland.lua` ailleurs, puis relancer `install.sh`.
Les réglages propres à un PC (écrans) vont dans `~/.config/hypr/monitors.lua`, chargé s'il existe.

`install.sh` ajoute à la fin, avec une sauvegarde `.bak` avant :

- `require("shell-fedora-hyprland")` (lien `~/.config/hypr/shell-fedora-hyprland.lua` vers le dépôt) ;
- le contenu de [`hyprland/demarrage.lua`](../hyprland/demarrage.lua), si aucun `.lua` de `~/.config/hypr` ne lance déjà le shell :
  lancement du shell (par `outils/gardien.sh`, qui le relance s'il plante et verrouille à sa place s'il ne repart plus), presse-papiers, agent polkit et raccourcis. Il remplace les raccourcis déjà posés
  sur ces touches (`Super+D`, `Super+V`, `Super+Z`, `Super+L`, `Alt+Tab`, `Alt+²`, `Impr. écran`, luminosité, touches média). À la main : copier ce fichier à la fin de `hyprland.lua`.

Le verrouillage, l'extinction de l'écran et la veille automatiques sont dans le shell (il lance `swayidle`) et se règlent dans ses paramètres :
`install.sh` met en commentaire l'ancienne ligne `swayidle` de `hyprland.lua`.

Les touches volume restent sur `wpctl` (l'OSD suit tout seul).

Pour qu'un raccourci suive la page « Logiciels par défaut » des paramètres (`shell-defaut` est installé par `install.sh`) :

```lua
local terminal = "~/.local/bin/shell-defaut lancer terminal || kitty"
hl.bind("SUPER + T", hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + B", hl.dsp.exec_cmd("~/.local/bin/shell-defaut lancer web"))   -- aussi : fichiers, courriel, agenda, photos, musique, videos, pdf, texte
```

## À retirer

- `hyprpaper`, `hyprlock`, `hypridle`, `waybar`, `mako`… : fond, verrouillage, pastille et notifications sont dans le shell.

## Colonnes défilantes et espaces empilés verticalement

```lua
hl.config({
    general  = { layout = "scrolling" },
    gestures = { workspace_swipe_create_new = true },   -- toujours un espace vide en bas
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })  -- défiler dans l'espace
hl.gesture({ fingers = 3, direction = "vertical",   action = "workspace" })    -- changer d'espace
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "default", style = "slidevert" })
```

Vue d'ensemble (Super+O) : plugin [hyprland-scroll-overview](https://github.com/yayuuu/hyprland-scroll-overview),
compilé par `install.sh` et chargé au démarrage (`outils/vue-ensemble.sh`, lancé par `shell-fedora-hyprland.lua`). Après une mise à jour de Hyprland,
il est recompilé tout seul à la connexion suivante (une minute ou deux ; `hyprland-devel` doit suivre la version de Hyprland).
S'il ne peut pas l'être, un message le dit, `Super+O` ne fait rien et le reste marche ; le détail est dans `~/.local/share/shell-fedora-hyprland/vue-ensemble/compilation.log`,
et `outils/vue-ensemble.sh --compiler` réessaie. Déjà installé par `hyprpm` : le script n'y touche pas.
Ses options ne se posent qu'une fois le plugin chargé, sinon Hyprland affiche au démarrage « unknown config key 'plugin.scrolloverview…' » :

```lua
local function pluginCharge(nom)
    for _, p in ipairs(hl.get_loaded_plugins() or {}) do
        if p.name == nom then return true end
    end
    return false
end
if pluginCharge("scrolloverview") then
    hl.config({ plugin = { scrolloverview = { --[[ … ]] } } })
end
```
Installé par `hyprpm` : après chaque mise à jour de Hyprland, `hyprpm update`, sinon il ne se charge plus (« Mises à jour du shell » le propose).
Le shell ajoute le coin actif en haut à gauche (`modules/coin/Coin.qml`) : la souris dans le coin ouvre ou ferme la vue.

## Liens « Paramètres … »

Ils lancent les commandes de `~/.config/shell-fedora-hyprland/config.json` (`nm-connection-editor`, `blueman-manager` et `pavucontrol` par défaut, installés par `install.sh`) ; une commande vide (`[]`) masque le lien.
Le bouton batterie ouvre la page Énergie du shell (modes d'alimentation).

## Facultatif

- `decoration = { rounding = 12 }` : l'arrondi des fenêtres de la maquette.
- `gaps_out` est lu dans `hyprland.lua` seulement ; si la config est découpée en plusieurs fichiers, l'écart peut être faux.
