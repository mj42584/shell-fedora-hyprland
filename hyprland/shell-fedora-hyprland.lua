-- shell-fedora-hyprland : réglages Hyprland (0.55 ou plus, config en Lua).
-- Chargé à la fin de ~/.config/hypr/hyprland.lua par install.sh :
--   require("shell-fedora-hyprland")   (lien ~/.config/hypr/shell-fedora-hyprland.lua vers ce fichier)
-- Le démarrage du shell et les raccourcis sont dans hyprland.lua (install.sh y copie demarrage.lua) : voir docs/hyprland.md.

-- Le shell anime lui-même ses panneaux, bulles et OSD : pas de fondu de Hyprland par-dessus.
hl.layer_rule({
    name    = "shell-fedora-hyprland-sans-anim",
    match   = { namespace = "^shell-fedora-hyprland-" },
    no_anim = true,
})

-- Mochi (docs/mochi.md) : lui (« Mochi »), ses bulles et son menu (« mochi ») sont posés par-dessus les fenêtres, sur tous les espaces.
-- Ses autres fenêtres (émotes, Focus…) ont leur propre titre : flottantes, mais des fenêtres comme les autres.
hl.window_rule({
    name  = "shell-fedora-hyprland-mochi-fenetres",
    match = { class = "^mochi$", xwayland = true },
    float = true,
})
hl.window_rule({
    name             = "shell-fedora-hyprland-mochi",
    match            = { class = "^mochi$", title = "^[Mm]ochi$", xwayland = true },
    pin              = true,
    border_size      = 0,
    rounding         = 0,
    no_shadow        = true,
    no_blur          = true,
    no_dim           = true,
    no_anim          = true,
})
-- Le personnage seul (« Mochi ») : la souris qui passe dessus laisse le clavier à la fenêtre. Son menu (« mochi ») le prend.
hl.window_rule({
    name            = "shell-fedora-hyprland-mochi-souris",
    match           = { class = "^mochi$", title = "^Mochi$", xwayland = true },
    no_follow_mouse = true,
})
-- Ses fenêtres (bulles) apparaissent sans prendre le clavier, sauf quand il l'a déjà : son menu, après un clic droit sur lui,
-- se ferme alors avec Échap ou un clic à côté.
local mochiDiscret = hl.window_rule({
    name             = "shell-fedora-hyprland-mochi-discret",
    match            = { class = "^mochi$", title = "^[Mm]ochi$", xwayland = true },
    no_initial_focus = true,
})
local function estMochi(f)
    return f ~= nil and f.class == "mochi" and f.title:lower() == "mochi"
end
hl.on("window.active", function(f)
    mochiDiscret:set_enabled(not estMochi(f))
end)
-- Sur un espace vide, Hyprland lui donne le clavier et le lui laisse ensuite (fenêtre épinglée) :
-- en arrivant sur un espace, on le rend à la dernière fenêtre utilisée.
hl.on("workspace.active", function(espace)
    if not estMochi(hl.get_active_window()) then return end
    local derniere
    for _, f in ipairs(espace:get_windows()) do
        if not estMochi(f) and f.focus_history_id >= 0 and (not derniere or f.focus_history_id < derniere.focus_history_id) then
            derniere = f
        end
    end
    if derniere then
        hl.dispatch(hl.dsp.focus({ window = "address:" .. derniere.address }))
    end
end)

-- Vue d'ensemble (Super+O, coin actif) : le plugin, recompilé quand Hyprland change
hl.on("hyprland.start", function()
    hl.exec_cmd([[sh -c 'exec "$(dirname "$(readlink -f ~/.config/hypr/shell-fedora-hyprland.lua)")/../outils/vue-ensemble.sh"']])
end)

-- Mochi, s'il est installé (après l'installation : hyprctl reload, ou se reconnecter)
local mochi = io.open(os.getenv("HOME") .. "/.local/bin/mochi")
if mochi then
    mochi:close()
    -- Ses réactions : outils/mochi.py lit ces événements et la fenêtre active, à la place de son extension GNOME.
    -- La touche elle-même n'est ni regardée ni transmise : seulement « une touche a été pressée ».
    hl.on("input.keyboard.key", function(_, _, etat)
        if etat == 1 then hl.dispatch(hl.dsp.event("mochi-touche")) end
    end)
    hl.bind("CTRL + ALT + E",         hl.dsp.event("mochi-catalogue"))
    hl.bind("CTRL + ALT + SHIFT + M", hl.dsp.event("mochi-labo"))
    -- Lancé avec la session. GDK_BACKEND=x11 : son menu et son déplacement ne marchent que par XWayland.
    -- Ses mises à jour réécrivent son .desktop : la variable y est remise à chaque fois.
    hl.on("hyprland.start", function()
        hl.exec_cmd([[sh -c '"$(dirname "$(readlink -f ~/.config/hypr/shell-fedora-hyprland.lua)")/../outils/mochi.py" & sed -i "s|^Exec=/|Exec=env GDK_BACKEND=x11 /|" "${XDG_DATA_HOME:-$HOME/.local/share}/applications/io.github.mochi_desktop.Mochi.desktop"; GDK_BACKEND=x11 exec ~/.local/bin/mochi']])
    end)
end

-- Démarrage de la session : noir, comme la fin de l'écran de connexion, jusqu'au fondu du fond d'écran du shell
-- (ni logo, ni fond d'écran par défaut, ni citation en bas de l'écran, et un fond noir au lieu du gris de Hyprland).
hl.config({
    misc = {
        disable_hyprland_logo    = true,
        force_default_wallpaper  = 0,
        disable_splash_rendering = true,
        background_color         = "rgb(000000)",
        -- Shell planté écran verrouillé : relancé, il peut reprendre le verrou (modules/verrou/Verrou.qml)
        allow_session_lock_restore = true,
    },
})
