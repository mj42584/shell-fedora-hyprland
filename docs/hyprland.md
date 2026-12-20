# Shell sous Hyprland (`~/.config/hypr/hyprland.lua`)

Le shell marche sous Niri **et** sous Hyprland (18 déc. 2026) : il regarde `HYPRLAND_INSTANCE_SIGNATURE` au démarrage
(`services/Compositeur.qml`). Sous Hyprland il utilise le module natif `Quickshell.Hyprland` (`services/Hypr.qml`).
Cible : **Hyprland 0.55 ou plus, config en Lua** (dispatchers `hl.dsp.…`). L'ancien format `hyprland.conf` n'est pas géré.

## Ce qui change par rapport à Niri

| | Niri | Hyprland |
|---|---|---|
| Espaces de travail | `niri msg event-stream` | `Hyprland.workspaces` (espaces spéciaux masqués) |
| Écart de 8 px sous la barre | `gaps` + `focus-ring width` de `config.kdl` | `gaps_out` + `border_size` de `hyprland.lua` |
| Bordure à l'accent | fichier `niri-accent.kdl` inclus | `hyprctl eval` au démarrage, au changement d'accent et après chaque rechargement |
| Capture d'écran (`Impr. écran`, centre de contrôle) | outil du shell ; Fenêtre par Niri | outil du shell ; Fenêtre par `hyprctl activewindow` + `grim` |
| Se déconnecter | `Quit` | `hl.dsp.exit()` |
| Disposition clavier (verrouillage) | événements Niri | `hyprctl devices` puis l'événement `activelayout` |
| Animations des surfaces du shell | — | coupées par `hl.layer_rule` (`hyprland/shell-fedora-niri.lua`) |

## À mettre dans `hyprland.lua`

`install.sh` ajoute à la fin `require("shell-fedora-niri")` (lien `~/.config/hypr/shell-fedora-niri.lua` vers le dépôt).
Le reste est à écrire soi-même :

```lua
local shell  = "qs -c shell-fedora-niri"
local verrou = shell .. " ipc call verrou verrouiller"
local inactif = shell .. " ipc call verrou inactivite"   -- ignoré tant que l'anti-veille est actif

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user reset-failed")   -- efface les échecs de la session d'avant (alerte « Failed units » à la reconnexion)
    hl.exec_cmd(shell)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("swayidle -w lock '" .. verrou .. "' timeout 300 '" .. inactif .. "' before-sleep '" .. verrou .. "'")
end)

hl.bind("SUPER + D", hl.dsp.exec_cmd(shell .. " ipc call lanceur basculer"))
hl.bind("SUPER + V", hl.dsp.exec_cmd(shell .. " ipc call glyphes basculer presse"))
hl.bind("SUPER + Z", hl.dsp.exec_cmd(shell .. " ipc call pleinecran basculer"))
hl.bind("Print",     hl.dsp.exec_cmd(shell .. " ipc call capture ouvrir"))   -- outil de capture ; arrête aussi un enregistrement
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(shell .. " ipc call luminosite monter"),  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(shell .. " ipc call luminosite baisser"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(shell .. " ipc call media basculer"),  { locked = true })   -- lecteur MPRIS du panneau de l'heure
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(shell .. " ipc call media pause"),     { locked = true })
hl.bind("XF86AudioStop",  hl.dsp.exec_cmd(shell .. " ipc call media pause"),     { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(shell .. " ipc call media suivant"),   { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(shell .. " ipc call media precedent"), { locked = true })
```

Les touches volume restent sur `wpctl` (l'OSD suit tout seul).

## À retirer

- **`hyprpolkitagent`** : le shell est son propre agent polkit (`outils/agent-polkit.py`) et un seul agent peut s'enregistrer.
- `hyprpaper`, `hyprlock`, `hypridle`, `waybar`, `mako`… : fond, verrouillage, barre et notifications sont dans le shell.

## Comme niri : colonnes défilantes et espaces empilés verticalement

```lua
hl.config({
    general  = { layout = "scrolling" },
    gestures = { workspace_swipe_create_new = true },   -- toujours un espace vide en bas
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })  -- défiler dans l'espace
hl.gesture({ fingers = 3, direction = "vertical",   action = "workspace" })    -- changer d'espace
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "default", style = "slidevert" })
```

Vue d'ensemble (Super+O, comme niri) : plugin [hyprland-scroll-overview](https://github.com/yayuuu/hyprland-scroll-overview),
installé par `hyprpm` (paquets `hyprland-devel cmake meson gcc-c++`), chargé au démarrage par `hl.exec_cmd("hyprpm reload")`.
Après chaque mise à jour de Hyprland : `hyprpm update`, sinon il ne se charge plus.
Le shell ajoute le coin actif en haut à gauche (`modules/coin/Coin.qml`) : la souris dans le coin ouvre ou ferme la vue.

## Liens « Paramètres … »

Ils lancent les commandes de `~/.config/shell-fedora-niri/config.json` (gnome-control-center par défaut).
Sans GNOME : `nm-connection-editor`, `blueman-manager`, `pavucontrol` ; une commande vide (`[]`) masque le lien.
Le bouton batterie ouvre la page Énergie du shell (modes d'alimentation).

## Facultatif

- `decoration = { rounding = 12 }` : l'arrondi des fenêtres de la maquette. Le centre de contrôle prend `12 + border_size`.
- `gaps_out` est lu dans `hyprland.lua` seulement ; si la config est découpée en plusieurs fichiers, l'écart peut être faux.
