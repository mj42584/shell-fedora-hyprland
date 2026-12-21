<div align="center">

# 🌙 shell-fedora-hyprland

**Un shell minimal pour [Hyprland](https://hypr.land) sur Fedora, qui sait se faire oublier, en beauté.**

![Bureau avec le centre de contrôle ouvert](docs/captures/centre.png)

</div>

## L'idée

Un bureau, c'est d'abord les fenêtres. Le shell reste en retrait : une barre fine ou une simple pastille,
qui disparaît en plein écran, un dock qui ne monte que quand on va le chercher. Quand on a besoin de lui,
il est là, soigné et sans surprise.

Rien n'est réinventé pour le plaisir : pourquoi repartir de zéro quand d'autres ont déjà trouvé ce qui marche ?
La structure et les gestes viennent de **GNOME**, la pastille et ses pages de **macOS / iOS**,
le presse-papiers et la capture de **Windows 11**. Le reste : des panneaux opaques, des animations douces
et les couleurs tirées du fond d'écran.

Écrit en [Quickshell](https://quickshell.org) (QML).

## Ce qu'il fait

- **Une barre de 28 px, ou une pastille** (clic droit sur l'heure) qui s'étire en panneau : notifications, réglages, lecture.
- **Plein écran** (`Super+Z`) : plus rien, la barre revient au bord haut.
- **Centre de contrôle** à la GNOME : son, luminosité, Wi-Fi, Bluetooth, énergie, anti-veille…
- **Notifications** discrètes : une bulle, puis un point près de l'heure.
- **Lanceur** (`Super+D`), **presse-papiers et émojis** (`Super+V`), **capture d'écran** (`Impr. écran`).
- **Dock** masqué, **lecteur multimédia**, **verrouillage**, **écran de connexion** assorti.
- Couleurs du fond d'écran (matugen), trois thèmes, plusieurs écrans, tout au clavier.

<table>
  <tr>
    <td width="50%"><img src="docs/captures/pastille-ouverte.png" alt="Pastille ouverte"><br><sub>La pastille, ouverte</sub></td>
    <td width="50%"><img src="docs/captures/pleinecran.png" alt="Plein écran"><br><sub>Plein écran : rien que les fenêtres</sub></td>
  </tr>
</table>

Plus de captures dans [`docs/captures/`](docs/captures/).

## Installation

Fedora, Hyprland 0.55 ou plus (config en Lua).

```bash
git clone https://github.com/mj42584/shell-fedora-hyprland ~/.config/quickshell/shell-fedora-niri
~/.config/quickshell/shell-fedora-niri/install.sh
```

Le script installe les paquets, branche matugen et Papirus, et ajoute le shell à `~/.config/hypr/hyprland.lua`
(avec une sauvegarde). Il ne supprime rien et liste les lignes de l'ancien shell (waybar, mako…) à retirer.
Puis se déconnecter et se reconnecter. Installation à la main : [`docs/hyprland.md`](docs/hyprland.md).

> Le dossier et la config gardent l'ancien nom `shell-fedora-niri`.

## Hyprland à la Niri

Le shell va de pair avec un Hyprland en **colonnes défilantes**, comme Niri : les fenêtres s'alignent
côte à côte sur un ruban infini, et l'on défile de l'une à l'autre au lieu de les voir rétrécir.
Les espaces de travail s'empilent **verticalement**, toujours avec un espace vide en bas.

- Trois doigts à l'horizontale : défiler dans l'espace. À la verticale : changer d'espace.
- Vue d'ensemble (`Super+O` ou coin en haut à gauche) avec le plugin hyprland-scroll-overview.

La config (`layout = "scrolling"`, gestes, animation verticale, plugin) est dans [`docs/hyprland.md`](docs/hyprland.md).

## Réglages

`~/.config/shell-fedora-niri/config.json` : barre ou pastille, thème, accent, dossier des fonds, commandes externes.
Commandes IPC : `qs -c shell-fedora-niri ipc show`.

## Pour aller plus loin

- [`CLAUDE.md`](CLAUDE.md) : la spécification complète.
- [`docs/tests.md`](docs/tests.md) : la checklist de test.
- [`greeter/`](greeter/) : l'écran de connexion (greetd).
- [`design/`](design/) : la maquette de référence.
