# Changements à faire dans `~/.config/niri/config.kdl`

`install.sh`, à la racine du dépôt, fait tout cela d'un coup : il ajoute à la fin de `config.kdl`
`include "../quickshell/shell-fedora-niri/niri/shell-fedora-niri.kdl"` (démarrage et raccourcis ci-dessous)
et l'include de l'accent. Cette page sert à le faire à la main. Après modification : `niri validate`, puis les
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
- le raccourci `Mod+D` vers fuzzel ou rofi ;
- l'ancien historique du presse-papiers : `spawn-at-startup "wl-paste" … "cliphist" "store"` (le shell les lance, sinon
  chaque copie est enregistrée deux fois) et `Mod+Alt+V` vers fuzzel (remplacé par `Mod+V`) ;
- un raccourci vers `swaylock` (pas de raccourci de verrouillage pour l'instant, voir CLAUDE.md) ;
- `spawn-at-startup "swaybg" …` : le shell dessine maintenant le fond d'écran lui-même ;
- l'ancien sélecteur de fond sur `Mod+Shift+W` (le fond se choisit dans le lanceur : « wallpaper », puis Ctrl+W) ;
- les touches volume / luminosité qui appellent `swayosd-client` (remplacées ci-dessous).

## 3. Ajouter

```kdl
// Shell Quickshell
spawn-at-startup "qs" "-c" "shell-fedora-niri"

// Verrouillage après 5 min d'inactivité, et avant la mise en veille
spawn-at-startup "swayidle" "-w" \
    "timeout" "300" "qs -c shell-fedora-niri ipc call verrou inactivite" \
    "before-sleep" "qs -c shell-fedora-niri ipc call verrou verrouiller" \
    "lock" "qs -c shell-fedora-niri ipc call verrou verrouiller"

// Historique du presse-papiers (texte et images) pour Super+V
spawn-at-startup "wl-paste" "--watch" "cliphist" "store"
spawn-at-startup "wl-paste" "--type" "image" "--watch" "cliphist" "store"

binds {
    // Lanceur
    Mod+D hotkey-overlay-title="Lanceur" { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "lanceur" "basculer"; }

    // Capture d'écran : l'outil du shell (Zone / Écran / Fenêtre), comme GNOME
    Print hotkey-overlay-title="Capture d'écran" { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "capture" "ouvrir"; }
    // Presse-papiers, émojis et caractères (comme Win+V de Windows 11)
    Mod+V hotkey-overlay-title="Presse-papiers et émojis" { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "glyphes" "basculer" "presse"; }

    // Plein écran : ni barre ni pastille ; un second Super+Z les remet
    Mod+Z hotkey-overlay-title="Plein écran" { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "pleinecran" "basculer"; }

    // Volume : wpctl règle Pipewire, l'OSD du shell suit tout seul
    XF86AudioRaiseVolume allow-when-locked=true { spawn "wpctl" "set-volume" "-l" "1" "@DEFAULT_AUDIO_SINK@" "5%+"; }
    XF86AudioLowerVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"; }
    XF86AudioMute        allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
    XF86AudioMicMute     allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"; }

    // Lecture : le shell pilote le lecteur MPRIS affiché dans le panneau de l'heure
    XF86AudioPlay  allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "media" "basculer"; }
    XF86AudioPause allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "media" "pause"; }
    XF86AudioStop  allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "media" "pause"; }
    XF86AudioNext  allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "media" "suivant"; }
    XF86AudioPrev  allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "media" "precedent"; }

    // Luminosité : le shell règle (brightnessctl) et affiche l'OSD
    XF86MonBrightnessUp   allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "luminosite" "monter"; }
    XF86MonBrightnessDown allow-when-locked=true { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "luminosite" "baisser"; }
}
```

Pas de fond transparent pour les espaces de travail (15 déc.) : avec `layout { background-color "transparent" }`
et la règle `place-within-backdrop` sur `shell-fedora-niri-fond`, le fond restait fixe et apparaissait dans la vue d'ensemble,
mais l'ombre des fenêtres, coupée net au bord des espaces pendant leur glissement, laissait une bande grise.
Le fond d'écran est donc dessiné sur chaque espace et glisse avec eux ; la vue d'ensemble garde le gris de Niri.

Si `binds { … }` existe déjà, n'y ajouter que les lignes (un seul bloc `binds` dans le fichier).
Si `Mod+Z` ou `Mod+V` est déjà pris dans `binds`, retirer l'ancienne ligne. `Mod+V` est, dans la config
par défaut de Niri, « fenêtre flottante / en mosaïque » (`toggle-window-floating`) : la déplacer sur une autre touche
si elle sert (par exemple `Mod+Shift+F`).

### Bordure de la fenêtre active à la couleur de l'accent

Le shell écrit `~/.config/shell-fedora-niri/niri-accent.kdl` (couleur active du focus-ring et de la bordure)
et le réécrit quand l'accent change (matugen ou `accent` dans `config.json`). Niri (25.11 ou plus) l'inclut et le recharge à chaud.
Ajouter **à la fin** de `config.kdl` (un include remplace ce qui est écrit avant lui) :

```kdl
include "../shell-fedora-niri/niri-accent.kdl"
```

Le fichier doit exister avant que Niri lise la config : lancer le shell une fois avant d'ajouter la ligne.
Avec Niri 26.04 ou plus, `include optional=true "../shell-fedora-niri/niri-accent.kdl"` évite l'erreur s'il manque.

## 4. Facultatif

- Les `gaps` de `layout` peuvent rester à leur valeur : le shell les lit dans `config.kdl` et réserve
  juste ce qu’il faut pour garder 8 px de fond d’écran entre la barre (ou la pastille) et l’anneau de focus (sa largeur est lue aussi).
- Émojis directement, comme Win+. de Windows 11 (`Mod+Period` est « sortir la fenêtre de la colonne » par défaut) :
  `Mod+Period { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "glyphes" "basculer" "emojis"; }`.
- Plus tard, une bascule barre / pastille au clavier :
  `Mod+B { spawn "qs" "-c" "shell-fedora-niri" "ipc" "call" "barre" "basculer"; }`.

## Commandes IPC disponibles

```bash
qs -c shell-fedora-niri ipc show     # liste complète
qs -c shell-fedora-niri ipc call lanceur basculer
qs -c shell-fedora-niri ipc call panneau centre | notifications | fermer
qs -c shell-fedora-niri ipc call panneau page wifi | bluetooth | energie | son | antiveille | eteindre
qs -c shell-fedora-niri ipc call glyphes basculer presse | emojis | caracteres
qs -c shell-fedora-niri ipc call barre basculer
qs -c shell-fedora-niri ipc call pleinecran basculer
qs -c shell-fedora-niri ipc call capture ouvrir
qs -c shell-fedora-niri ipc call verrou verrouiller
qs -c shell-fedora-niri ipc call antiveille basculer | desactiver
qs -c shell-fedora-niri ipc call antiveille activer 60   # minutes, 0 = jusqu'à désactivation
qs -c shell-fedora-niri ipc call luminosite monter | baisser
qs -c shell-fedora-niri ipc call extinction eteindre | redemarrer
qs -c shell-fedora-niri ipc call fond suivant | precedent | actuel
qs -c shell-fedora-niri ipc call fond choisir ~/Pictures/Wallpapers/mer.jpg
```
