-- Config Hyprland (Lua, 0.55 ou plus) livrée avec le shell : colonnes défilantes et raccourcis comme sous niri.
-- install.sh la copie dans ~/.config/hypr/hyprland.lua s'il n'y a pas encore de config ; à modifier librement ensuite.
-- Il ajoute à la fin le lancement du shell et ses raccourcis (Super+D, V, Z, L, Alt+Tab, Impr. écran, luminosité, touches média).
-- Doc : https://wiki.hypr.land/configuring/ ; l'exemple officiel complet est dans /usr/share/hypr/hyprland.lua

---------------- Écrans ----------------
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
-- Réglages propres à ce PC : ~/.config/hypr/monitors.lua, écrit par exemple par nwg-displays
pcall(require, "monitors")

---------------- Programmes ----------------
local terminal = "~/.local/bin/shell-defaut lancer terminal || kitty"

---------------- Environnement ----------------
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
local qt6ct = io.open("/usr/bin/qt6ct")
if qt6ct then
    qt6ct:close()
    hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
end

---------------- Apparence et disposition ----------------
hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = 12,
        border_size = 2,
        -- "scrolling" = colonnes défilantes, comme niri. Mettre "dwindle" pour des tuiles classiques.
        layout      = "scrolling",
    },
    decoration = {
        rounding = 12,
        -- Flou plus lisse (3 passes) : sinon il paraît pixelisé dans la vue d'ensemble
        blur = {
            enabled           = true,
            size              = 8,
            passes            = 3,
            noise             = 0,
            new_optimizations = true,
        },
    },
    xwayland = {
        force_zero_scaling = true,
    },
    gestures = {
        workspace_swipe_create_new = true,
    },
    ecosystem = {
        no_update_news = true,
    },
    -- Comme niri : nouvelle colonne à 2/3, préréglages 1/3 - 1/2 - 2/3, une fenêtre seule garde sa largeur,
    -- pas de bouclage au bout de la bande
    scrolling = {
        column_width             = 0.75,
        explicit_column_widths   = "0.333, 0.5, 0.667, 0.75, 1.0",
        fullscreen_on_one_column = false,
        focus_fit_method         = 1,
        wrap_focus               = false,
        wrap_swapcol             = false,
    },
    cursor = {
        no_warps = true,
    },
    dwindle = {
        preserve_split = true,
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        -- Une appli qui demande le premier plan (clic sur sa notification…) l'obtient
        focus_on_activate       = true,
    },
    input = {
        -- Se change aussi dans les paramètres du shell, page Langue, sans toucher à ce fichier
        kb_layout    = "us",
        kb_variant   = "",
        numlock_by_default = true,
        -- 2 = le focus clavier ne suit pas la souris (clic pour focaliser), comme niri
        follow_mouse = 2,
        touchpad = {
            natural_scroll = true,
            tap_to_click   = true,
        },
    },
})

-- Comme niri : horizontal = défiler les colonnes, vertical = changer d'espace (empilés verticalement)
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })
hl.gesture({ fingers = 3, direction = "vertical",   action = "workspace" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "default", style = "slidevert" })

---------------- Raccourcis (calqués sur ceux de niri) ----------------
local mod = "SUPER"
local function key(k) return mod .. " + " .. k end
local D = hl.dispatch

-- Applis et session
hl.bind(key("T"), hl.dsp.exec_cmd(terminal))
hl.bind(key("ALT + S"), hl.dsp.exec_cmd("pkill orca || exec orca"), { locked = true })
hl.bind(key("Q"), hl.dsp.window.close())
hl.bind(key("SHIFT + E"), hl.dsp.exit())
hl.bind("CTRL + ALT + Delete", hl.dsp.exit())
hl.bind(key("SHIFT + P"), hl.dsp.dpms({ action = "disable" }))

-- Mod+F (maximize-column) : la colonne prend toute la largeur, les autres restent sur la bande ;
-- un second appui lui rend sa largeur d'avant
local avantMax = {}
hl.bind(key("F"), function()
    local w = hl.get_active_window()
    if not w or w.floating then return end
    if w.fullscreen ~= 0 then
        D(hl.dsp.window.fullscreen({ mode = "maximized" }))
        return
    end
    if avantMax[w.address] then
        D(hl.dsp.layout("colresize " .. avantMax[w.address]))
        avantMax[w.address] = nil
    else
        local m = hl.get_active_monitor()
        local frac = w.size.x / (m.width / m.scale)
        local proche, ecart = 0.667, 2
        for _, v in ipairs({ 0.333, 0.5, 0.667, 0.75 }) do
            if math.abs(v - frac) < ecart then proche, ecart = v, math.abs(v - frac) end
        end
        avantMax[w.address] = proche
        D(hl.dsp.layout("colresize 1.0"))
    end
end)
hl.bind(key("SHIFT + F"), hl.dsp.window.fullscreen({ mode = "fullscreen" }))   -- fullscreen-window
hl.bind(key("M"),         hl.dsp.window.fullscreen({ mode = "maximized" }))    -- maximize-window-to-edges
hl.bind(key("CTRL + F"),  hl.dsp.layout("fit expand"))                         -- expand-column-to-available-width
hl.bind(key("C"),         hl.dsp.layout("center"))                             -- center-column
hl.bind(key("CTRL + C"),  hl.dsp.layout("fit visible"))                        -- center-visible-columns
hl.bind(key("R"),         hl.dsp.layout("colresize +conf"))                    -- switch-preset-column-width
hl.bind(key("SHIFT + R"), hl.dsp.layout("colresize -conf"))
hl.bind(key("minus"),     hl.dsp.layout("colresize -0.1"))                     -- set-column-width -10%
hl.bind(key("equal"),     hl.dsp.layout("colresize +0.1"))
hl.bind(key("space"),     hl.dsp.window.float({ action = "toggle" }))
hl.bind(key("ALT + V"),   hl.dsp.window.float({ action = "toggle" }))          -- toggle-window-floating
hl.bind(key("W"),         hl.dsp.group.toggle())                               -- ~ toggle-column-tabbed-display (groupe à onglets)

-- Colonnes : consume / expel
hl.bind(key("bracketleft"),  hl.dsp.layout("consume_or_expel prev"))
hl.bind(key("bracketright"), hl.dsp.layout("consume_or_expel next"))
hl.bind(key("comma"),        hl.dsp.layout("consume"))
hl.bind(key("period"),       hl.dsp.layout("expel"))

-- Focus et déplacement : flèches et hjkl
local dirs = {
    { "left",  "H", "left",  "l" },
    { "right", "L", "right", "r" },
    { "up",    "K", "up",    nil },
    { "down",  "J", "down",  nil },
}
for _, d in ipairs(dirs) do
    local fleche, lettre, direction, col = d[1], d[2], d[3], d[4]
    for _, k in ipairs({ fleche, lettre }) do
        -- Super + ↑ ↓ : changer d'espace, plus bas ; K et J passent d'une fenêtre à l'autre dans la colonne
        if col or k == lettre then hl.bind(key(k), hl.dsp.focus({ direction = direction })) end
        if col then
            hl.bind(key("CTRL + " .. k), hl.dsp.layout("swapcol " .. col))           -- move-column-left/right
        else
            hl.bind(key("CTRL + " .. k), hl.dsp.window.move({ direction = direction })) -- move-window-up/down
        end
        -- Écrans
        hl.bind(key("SHIFT + " .. k),        hl.dsp.focus({ monitor = direction:sub(1, 1) }))
        hl.bind(key("SHIFT + CTRL + " .. k), hl.dsp.window.move({ monitor = direction:sub(1, 1) }))
    end
end

-- Première / dernière colonne (focus-column-first/last, move-column-to-first/last)
local function jusquauBout(msg)
    return function()
        for _ = 1, 50 do
            local a = hl.get_active_window()
            if not a then return end
            local x = a.at.x
            D(hl.dsp.layout(msg))
            local b = hl.get_active_window()
            if not b or (b.address == a.address and b.at.x == x) then return end
        end
    end
end
hl.bind(key("Home"),        jusquauBout("focus l"))
hl.bind(key("End"),         jusquauBout("focus r"))
hl.bind(key("CTRL + Home"), jusquauBout("swapcol l"))
hl.bind(key("CTRL + End"),  jusquauBout("swapcol r"))

-- Espaces de travail, empilés verticalement : code:10..18 = touches 1..9 (marche en AZERTY)
for i = 1, 9 do
    local code = "code:" .. (i + 9)
    hl.bind(key(code),              hl.dsp.focus({ workspace = i }))
    hl.bind(key("CTRL + " .. code), hl.dsp.window.move({ workspace = i }))
end
-- L'espace suivant (1) ou précédent (-1) de l'écran, sans boucler. Après le dernier, un espace vide, un seul (comme le geste)
local function espace(sens)
    return function()
        local ici = hl.get_active_workspace()
        if not ici or ici.special then return end
        local cible, pris = nil, {}
        for _, e in ipairs(hl.get_workspaces()) do
            pris[e.id] = true
            if e.id > 0 and e.monitor and e.monitor.name == ici.monitor.name and (e.id - ici.id) * sens > 0
                and (not cible or (cible - e.id) * sens > 0) then cible = e.id end
        end
        if not cible and sens > 0 and not ici.is_empty then
            cible = ici.id + 1
            while pris[cible] do cible = cible + 1 end
        end
        if cible then D(hl.dsp.focus({ workspace = cible })) end
    end
end
for _, k in ipairs({ { "down", "up" }, { "Page_Down", "Page_Up" }, { "U", "I" } }) do
    hl.bind(key(k[1]), espace(1))
    hl.bind(key(k[2]), espace(-1))
end
for _, k in ipairs({ { "Page_Down", "Page_Up" }, { "U", "I" } }) do
    hl.bind(key("CTRL + " .. k[1]), hl.dsp.window.move({ workspace = "e+1" })) -- move-column-to-workspace-down
    hl.bind(key("CTRL + " .. k[2]), hl.dsp.window.move({ workspace = "e-1" }))
end

-- Molette (Super + Ctrl + molette : envoyer la fenêtre dans l'espace voisin ; Super + Maj + molette ou molette horizontale : colonnes)
hl.bind(key("CTRL + mouse_down"),        hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(key("CTRL + mouse_up"),          hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(key("SHIFT + mouse_down"),       hl.dsp.focus({ direction = "right" }))
hl.bind(key("SHIFT + mouse_up"),         hl.dsp.focus({ direction = "left" }))
hl.bind(key("mouse_right"),              hl.dsp.focus({ direction = "right" }))
hl.bind(key("mouse_left"),               hl.dsp.focus({ direction = "left" }))
hl.bind(key("CTRL + SHIFT + mouse_down"), hl.dsp.layout("swapcol r"))
hl.bind(key("CTRL + SHIFT + mouse_up"),   hl.dsp.layout("swapcol l"))

-- Souris : Super + clic gauche / droit pour déplacer / redimensionner
hl.bind(key("mouse:272"), hl.dsp.window.drag(),   { mouse = true })
hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- Captures sans l'outil du shell : fenêtre active dans le presse-papiers, écran dans Images › Screenshots
hl.bind("ALT + Print",  hl.dsp.exec_cmd('grim -g "$(hyprctl activewindow -j | jq -r \'"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])"\')" - | wl-copy'))
hl.bind("CTRL + Print", hl.dsp.exec_cmd('d="$(xdg-user-dir PICTURES)/Screenshots"; mkdir -p "$d" && grim "$d/Screenshot from $(date "+%Y-%m-%d %H-%M-%S").png"'))

-- Son (actif même verrouillé)
local L, LR = { locked = true }, { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), LR)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      LR)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     L)
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   L)

---------------- Règles de fenêtres ----------------
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

---------------- Vue d'ensemble (plugin hyprland-scroll-overview, comme Super+O de niri) ----------------
-- Les options ne sont posées qu'une fois le plugin chargé (par le shell, au démarrage : outils/vue-ensemble.sh) : sinon la première lecture
-- de la config affiche « unknown config key 'plugin.scrolloverview…' » dans la barre d'erreurs
local function pluginCharge(nom)
    for _, p in ipairs(hl.get_loaded_plugins() or {}) do
        if p.name == nom then return true end
    end
    return false
end
if pluginCharge("scrolloverview") then hl.config({
    plugin = {
        scrolloverview = {
            scale           = 0.5,
            workspace_gap   = 100,
            layout          = "vertical",
            wallpaper       = 2,
            wallpaper_layer = "auto",
            blur            = true,
            shadow = {
                enabled = true,
                range   = 50,
            },
        },
    },
}) end
hl.bind(key("O"), function()
    if hl.plugin and hl.plugin.scrolloverview then
        -- Dans un raccourci, l'appel bascule directement ; ailleurs il renvoie un dispatcher
        local r = hl.plugin.scrolloverview.overview("toggle all")
        if type(r) == "function" or type(r) == "userdata" then hl.dispatch(r) end
    end
end)

-- Espace vide : la 1re fenêtre prend toute la largeur ; les suivantes s'ouvrent à 75 % (column_width)
hl.on("window.open", function(w)
    if not w or w.floating or not w.workspace then return end
    local tuiles = 0
    for _, f in ipairs(hl.get_workspace_windows(w.workspace) or {}) do
        if not f.floating then tuiles = tuiles + 1 end
    end
    if tuiles == 1 then
        hl.dispatch(hl.dsp.layout("colresize 1.0"))
    end
end)

-- Comme niri : image dans l'image de Firefox flottante
hl.window_rule({
    name  = "pip-flottant",
    match = { class = "firefox$", title = "^Picture-in-Picture$" },
    float = true,
})
