# Shell sous Hyprland (`~/.config/hypr/hyprland.lua`)

Le shell tourne sous Hyprland seulement (20 déc. 2026 : Niri n'est plus géré). Il passe par le module natif
`Quickshell.Hyprland` (`services/Hypr.qml`, derrière la façade `services/Compositeur.qml`).
Cible : **Hyprland 0.55 ou plus, config en Lua** (dispatchers `hl.dsp.…`). L'ancien format `hyprland.conf` n'est pas géré.

| | Hyprland |
|---|---|
| Espaces de travail | `Hyprland.workspaces` (espaces spéciaux masqués) |
| Écart de 8 px sous la barre | `gaps_out` + `border_size` de `hyprland.lua` |
| Bordure à l'accent | `hyprctl eval` au démarrage, au changement d'accent et après chaque rechargement |
| Capture d'écran, Fenêtre | `hyprctl activewindow` + `grim` |
| Se déconnecter | `hl.dsp.exit()` |
| Disposition clavier (verrouillage) | `hyprctl devices` puis l'événement `activelayout` |
| Animations des surfaces du shell | coupées par `hl.layer_rule` (`hyprland/shell-fedora-niri.lua`) |
| Mot de passe administrateur | `hyprpolkitagent` (le shell n'a plus d'agent polkit à lui) |
| Écran de connexion | greeter Quickshell dans un Hyprland minimal (`greeter/hyprland.lua`) |

## À mettre dans `hyprland.lua`

`install.sh` ajoute à la fin `require("shell-fedora-niri")` (lien `~/.config/hypr/shell-fedora-niri.lua` vers le dépôt).
Le reste est à écrire soi-même :

```lua
local shell  = "qs -c shell-fedora-niri"
local verrou = shell .. " ipc call verrou verrouiller"
local inactif = shell .. " ipc call verrou inactivite"   -- ignoré tant que l'anti-veille est actif

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user reset-failed")   -- efface les échecs de la session d'avant (alerte « Failed units » à la reconnexion)
    hl.exec_cmd("systemctl --user start hyprpolkitagent")   -- mot de passe administrateur (polkit)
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

- `hyprpaper`, `hyprlock`, `hypridle`, `waybar`, `mako`… : fond, verrouillage, barre et notifications sont dans le shell.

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
installé par `hyprpm` (paquets `hyprland-devel cmake meson gcc-c++`), chargé au démarrage par `hl.exec_cmd("hyprpm reload; hyprctl reload")`.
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
Après chaque mise à jour de Hyprland : `hyprpm update`, sinon il ne se charge plus.
Le shell ajoute le coin actif en haut à gauche (`modules/coin/Coin.qml`) : la souris dans le coin ouvre ou ferme la vue.

## Liens « Paramètres … »

Ils lancent les commandes de `~/.config/shell-fedora-niri/config.json` (gnome-control-center par défaut).
Sans GNOME : `nm-connection-editor`, `blueman-manager`, `pavucontrol` ; une commande vide (`[]`) masque le lien.
Le bouton batterie ouvre la page Énergie du shell (modes d'alimentation).

## Facultatif

- `decoration = { rounding = 12 }` : l'arrondi des fenêtres de la maquette. Le centre de contrôle prend `12 + border_size`.
- `gaps_out` est lu dans `hyprland.lua` seulement ; si la config est découpée en plusieurs fichiers, l'écart peut être faux.
