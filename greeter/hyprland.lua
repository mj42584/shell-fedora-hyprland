-- Hyprland minimal du greeter : pas de raccourcis, pas de fenêtres, seulement l'écran de connexion Quickshell.
-- Installé dans /etc/greetd/shell-fedora-hyprland/ par greeter/installer.sh ; lancé par lancer.sh
-- (installé en /usr/local/bin/shell-fedora-hyprland-greeter : SELinux interdit à greetd d'exécuter un fichier de /etc).

-- Disposition clavier du système (localectl, comme GNOME et GDM) ; « us » si rien n'est réglé
local function localectl(champ)
    local f = io.popen("localectl status 2>/dev/null")
    if not f then return "" end
    local texte = f:read("*a")
    f:close()
    return texte:match("X11 " .. champ .. ":%s*(%S+)") or ""
end
local disposition = localectl("Layout")

-- Curseur du bureau, recopié par outils/greeter-sync.sh ; Adwaita sinon
local theme = "/etc/greetd/shell-fedora-hyprland/theme/icons"
local f = io.open(theme .. "/curseur/taille")
local taille = f and f:read("*l")
if f then f:close() end
if taille then hl.env("XCURSOR_PATH", theme .. ":/usr/share/icons") end
hl.env("XCURSOR_THEME", taille and "curseur" or "Adwaita")
hl.env("XCURSOR_SIZE", taille or "24")

hl.config({
    input = {
        kb_layout          = disposition ~= "" and disposition or "us",
        kb_variant         = localectl("Variant"),
        numlock_by_default = true,
        touchpad           = { natural_scroll = true },
    },
    -- Noir partout : ni logo, ni fond par défaut, ni texte ; le greeter fait ses propres fondus
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = 0xff000000,
        -- Lancé sans start-hyprland exprès : un plantage doit rendre la main à lancer.sh (secours tuigreet),
        -- pas redémarrer Hyprland en mode sans échec
        disable_watchdog_warning = true,
        enable_anr_dialog        = false,
    },
    ecosystem  = { no_update_news = true, no_donation_nag = true },
    animations = { enabled = false },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/local/bin/shell-fedora-hyprland-greeter-session")
end)

-- Secours : quitte le greeter graphique, lancer.sh repasse sur tuigreet
hl.bind("CTRL + ALT + BackSpace",
    hl.dsp.exec_cmd("touch /var/lib/greetd/.greeter-echec; hyprctl dispatch 'hl.dsp.exit()'"),
    { locked = true })
