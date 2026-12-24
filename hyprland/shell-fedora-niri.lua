-- shell-fedora-niri : réglages Hyprland (0.55 ou plus, config en Lua).
-- Chargé à la fin de ~/.config/hypr/hyprland.lua par install.sh :
--   require("shell-fedora-niri")   (lien ~/.config/hypr/shell-fedora-niri.lua vers ce fichier)
-- Le démarrage du shell et les raccourcis sont dans hyprland.lua (install.sh y copie demarrage.lua) : voir docs/hyprland.md.

-- Le shell anime lui-même ses panneaux, bulles et OSD : pas de fondu de Hyprland par-dessus.
hl.layer_rule({
    name    = "shell-fedora-niri-sans-anim",
    match   = { namespace = "^shell-fedora-niri-" },
    no_anim = true,
})

-- Les paramètres du shell sont une vraie fenêtre : flottante et centrée, pas dans la bande défilante.
hl.window_rule({
    name   = "shell-fedora-niri-parametres",
    match  = { title = "^Paramètres du shell$" },
    float  = true,
    center = true,
})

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
