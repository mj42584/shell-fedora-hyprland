
-- shell-fedora-niri (ajouté par install.sh) : lancement du shell et raccourcis, à modifier librement
do
    local shell   = "qs -c shell-fedora-niri"
    local verrou  = shell .. " ipc call verrou verrouiller"
    local inactif = shell .. " ipc call verrou inactivite"   -- ignoré tant que l'anti-veille est actif

    hl.on("hyprland.start", function()
        hl.exec_cmd("systemctl --user reset-failed")   -- efface les échecs de la session d'avant (alerte « Failed units » à la reconnexion)
        hl.exec_cmd("systemctl --user start hyprpolkitagent")   -- mot de passe administrateur (polkit)
        hl.exec_cmd(shell)
        hl.exec_cmd("wl-paste --type text --watch cliphist store")
        hl.exec_cmd("wl-paste --type image --watch cliphist store")
        hl.exec_cmd("swayidle -w lock '" .. verrou .. "' timeout 300 '" .. inactif .. "' before-sleep '" .. verrou .. "'")
    end)

    -- Remplace le raccourci déjà posé sur ces touches (Super+V, luminosité et touches média dans la config de base de Hyprland)
    local function raccourci(touches, appel, options)
        hl.unbind(touches)
        hl.bind(touches, hl.dsp.exec_cmd(shell .. " ipc call " .. appel), options)
    end
    raccourci("SUPER + D", "lanceur basculer")
    raccourci("SUPER + V", "glyphes basculer presse")
    raccourci("SUPER + Z", "pleinecran basculer")
    raccourci("Print",     "capture ouvrir")   -- outil de capture ; arrête aussi un enregistrement
    raccourci("XF86MonBrightnessUp",   "luminosite monter",  { locked = true, repeating = true })
    raccourci("XF86MonBrightnessDown", "luminosite baisser", { locked = true, repeating = true })
    raccourci("XF86AudioPlay",  "media basculer",  { locked = true })   -- lecteur MPRIS du panneau de l'heure
    raccourci("XF86AudioPause", "media pause",     { locked = true })
    raccourci("XF86AudioStop",  "media pause",     { locked = true })
    raccourci("XF86AudioNext",  "media suivant",   { locked = true })
    raccourci("XF86AudioPrev",  "media precedent", { locked = true })
end
