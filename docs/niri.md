# Changements à faire dans `~/.config/niri/config.kdl`

À appliquer à la main (rien n'a été modifié sur la machine). Après modification : `niri validate`, puis les
changements sont pris en compte à chaud (sauf `spawn-at-startup`, au prochain démarrage de la session).

## 1. Installer le shell

```bash
git clone https://github.com/mj42584/shell-fedora-niri ~/.config/quickshell/shell-fedora-niri
sudo dnf install gammastep python3-gobject    # éclairage nocturne, agent polkit
```

## 2. Retirer l'ancien shell

Supprimer (ou commenter avec `//`) les lignes qui lancent ou appellent :

- `spawn-at-startup "waybar"` (et `mako`, `swaync`, `swayosd-server`, l'agent polkit de MATE
  `/usr/libexec/polkit-mate-authentication-agent-1`, un ancien `swayidle`) ;
- le raccourci `Mod+D` vers fuzzel ou rofi (garder `Mod+Alt+V` et fuzzel pour cliphist) ;
- un raccourci vers `swaylock` (pas de raccourci de verrouillage pour l'instant, voir CLAUDE.md) ;
- les touches volume / luminosité qui appellent `swayosd-client` (remplacées ci-dessous).

## 3. Ajouter

```kdl
// Shell Quickshell
spawn-at-startup "qs" "-c" "shell-fedora-niri"

// Verrouillage après 5 min d'inactivité, et avant la mise en veille
spawn-at-startup "swayidle" "-w" \
    "timeout" "300" "qs -c shell-fedora-niri ipc call verrou verrouiller" \
    "before-sleep" "qs -c shell-fedora-niri ipc call verrou verrouiller" \
    "lock" "qs -c shell-fedora-niri ipc call verrou verrouiller"

binds {
    // Lanceur
    Mod+D hotkey-overlay-title="Lanceur" { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "lanceur" "basculer"; }

    // Volume : wpctl règle Pipewire, l'OSD du shell suit tout seul
    XF86AudioRaiseVolume allow-when-locked=true { spawn "wpctl" "set-volume" "-l" "1" "@DEFAULT_AUDIO_SINK@" "5%+"; }
    XF86AudioLowerVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"; }
    XF86AudioMute        allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
    XF86AudioMicMute     allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"; }

    // Luminosité : le shell règle (brightnessctl) et affiche l'OSD
    XF86MonBrightnessUp   allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "luminosite" "monter"; }
    XF86MonBrightnessDown allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "luminosite" "baisser"; }
}
```

Si `binds { … }` existe déjà, n'y ajouter que les lignes (un seul bloc `binds` dans le fichier).

## 4. Facultatif

- Écart de 16 px entre la barre et les fenêtres, comme sur la maquette : `layout { gaps 16 }`.
- Plus tard, une bascule barre / pastille au clavier :
  `Mod+B { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "barre" "basculer"; }`.

## Commandes IPC disponibles

```bash
qs -c shell-fedora-niri ipc show     # liste complète
qs -c shell-fedora-niri ipc call lanceur basculer
qs -c shell-fedora-niri ipc call panneau centre | notifications | fermer
qs -c shell-fedora-niri ipc call barre basculer
qs -c shell-fedora-niri ipc call verrou verrouiller
qs -c shell-fedora-niri ipc call luminosite monter | baisser
qs -c shell-fedora-niri ipc call extinction eteindre | redemarrer
```
