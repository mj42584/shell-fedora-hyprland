
-- shell-fedora-hyprland (ajouté par install.sh) : lancement du shell et raccourcis, à modifier librement
do
    local shell   = "qs -c shell-fedora-hyprland"

    hl.on("hyprland.start", function()
        hl.exec_cmd("systemctl --user reset-failed")   -- efface les échecs de la session d'avant (alerte « Failed units » à la reconnexion)
        hl.exec_cmd("systemctl --user start hyprpolkitagent")   -- mot de passe administrateur (polkit)
        hl.exec_cmd("~/.config/quickshell/shell-fedora-hyprland/outils/gardien.sh")   -- lance le shell, et le relance s'il plante
        hl.exec_cmd("wl-paste --type text --watch cliphist store")
        hl.exec_cmd("wl-paste --type image --watch cliphist store")
    end)

    -- Remplace le raccourci déjà posé sur ces touches (Super+V, luminosité et touches média dans la config de base de Hyprland)
    local function raccourci(touches, appel, options)
        hl.unbind(touches)
        hl.bind(touches, hl.dsp.exec_cmd(shell .. " ipc call " .. appel), options)
    end
    raccourci("SUPER + D", "lanceur basculer")
    raccourci("SUPER + V", "glyphes basculer presse")
    raccourci("SUPER + Z", "pleinecran basculer")
    raccourci("SUPER + L", "verrou animer")
    raccourci("Print",     "capture ouvrir")   -- outil de capture ; arrête aussi un enregistrement
    raccourci("XF86MonBrightnessUp",   "luminosite monter",  { locked = true, repeating = true })
    raccourci("XF86MonBrightnessDown", "luminosite baisser", { locked = true, repeating = true })
    raccourci("XF86AudioPlay",  "media basculer",  { locked = true })   -- lecteur MPRIS
    raccourci("XF86AudioPause", "media pause",     { locked = true })
    raccourci("XF86AudioStop",  "media pause",     { locked = true })
    raccourci("XF86AudioNext",  "media suivant",   { locked = true })
    raccourci("XF86AudioPrev",  "media precedent", { locked = true })

    -- Sélecteur de tâches (début)
    -- Raccourcis globaux, reçus par le shell sans lancer de commande : un Alt+Tab très court n'est jamais perdu.
    -- code:49 = la touche au-dessus de Tab (²) ; code:64 = Alt gauche, qui valide quand on le relâche, même si Tab est encore enfoncé.
    local function selecteur(touches, nom, options)
        hl.unbind(touches)
        hl.bind(touches, hl.dsp.global("shell-fedora-hyprland:" .. nom), options)
    end
    selecteur("ALT + Tab",             "appli-suivante",     { repeating = true })
    selecteur("ALT + SHIFT + Tab",     "appli-precedente",   { repeating = true })
    selecteur("ALT + code:49",         "fenetre-suivante",   { repeating = true })
    selecteur("ALT + SHIFT + code:49", "fenetre-precedente", { repeating = true })
    selecteur("ALT + code:64",         "alt-relache",        { release = true, transparent = true, non_consuming = true, ignore_mods = true })
    -- Sélecteur de tâches (fin)
end
