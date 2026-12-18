-- shell-fedora-niri : réglages Hyprland (0.55 ou plus, config en Lua).
-- Chargé à la fin de ~/.config/hypr/hyprland.lua par install.sh :
--   require("shell-fedora-niri")   (lien ~/.config/hypr/shell-fedora-niri.lua vers ce fichier)
-- Le démarrage du shell et les raccourcis restent dans hyprland.lua : voir docs/hyprland.md.

-- Le shell anime lui-même ses panneaux, bulles et OSD : pas de fondu de Hyprland par-dessus.
hl.layer_rule({
    name    = "shell-fedora-niri-sans-anim",
    match   = { namespace = "^shell-fedora-niri-" },
    no_anim = true,
})
