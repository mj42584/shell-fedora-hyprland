<div align="center">

# 🌙 shell-fedora-niri

**Un shell de bureau pour [Niri](https://github.com/YaLTeR/niri) ou [Hyprland](https://hypr.land) sur Fedora, écrit en [Quickshell](https://quickshell.org) (QML).**
La structure et le comportement de GNOME, en panneaux opaques, sans rien d'autre à l'écran.

![Bureau avec le centre de contrôle ouvert](docs/captures/centre.png)

</div>

> **État : jeune, tourne depuis peu sur le PC de l'auteur.** Captures prises sur Fedora, accent tiré du fond d'écran par matugen.

## Ce qu'il y a dedans

- **Barre de 28 px** : espaces de travail en points, date et heure, pilule Wi-Fi / son / batterie.
- **Ou une pastille** : clic droit sur l'heure, la barre devient une pastille centrée qui s'étire en panneau (Notifications / Réglages).
- **Centre de contrôle** à la GNOME : curseurs, tuiles, sous-pages Wi-Fi, Bluetooth, énergie, son, extinction.
- **Notifications** : bulle 5 s puis un point près de l'heure ; les urgentes restent tant que le problème dure.
- **Lanceur** (`Super+D`) : applis et fichiers ; tapez « wallpaper » pour changer de fond d'écran (`Ctrl+W`).
- **Capture d'écran** (`Impr. écran`) : image, vidéo avec le son, texte (OCR) ou pipette ; zone modifiable, écran ou fenêtre, comme GNOME.
- **Presse-papiers, émojis et caractères** (`Super+V`) : historique avec épingles, émojis en français et tons de peau, caractères spéciaux, comme Win+V de Windows 11.
- **Plein écran** (`Super+Z` ou clic du milieu sur l'heure) : la barre se cache, revient au bord haut.
- **Verrouillage**, **mot de passe administrateur** (polkit), **OSD** volume / luminosité, **témoins** micro / caméra / écran.
- **Couleurs du fond d'écran** avec matugen : accent, panneaux, bordure de la fenêtre active et dossiers Papirus suivent.
- Trois thèmes (sombre, mixte, clair), plusieurs écrans, navigation au clavier.

<table>
  <tr>
    <td width="50%"><img src="docs/captures/pastille-ouverte.png" alt="Pastille ouverte sur les réglages"><br><sub>Mode pastille : elle s'étire en panneau (Notifications / Réglages)</sub></td>
    <td width="50%"><img src="docs/captures/notifications.png" alt="Notifications et calendrier"><br><sub>Notifications non lues et calendrier, au clic sur l'heure</sub></td>
  </tr>
  <tr>
    <td><img src="docs/captures/fond.png" alt="Choix du fond d'écran dans le lanceur"><br><sub>« wallpaper » dans le lanceur, <code>Ctrl+W</code> pour l'appliquer</sub></td>
    <td><img src="docs/captures/lanceur.png" alt="Lanceur"><br><sub>Lanceur (<code>Super+D</code>)</sub></td>
  </tr>
  <tr>
    <td><img src="docs/captures/bulle.png" alt="Bulle de notification"><br><sub>Bulle de notification</sub></td>
    <td><img src="docs/captures/pleinecran.png" alt="Plein écran"><br><sub>Plein écran (<code>Super+Z</code>)</sub></td>
  </tr>
</table>

Toutes les captures sont dans [`docs/captures/`](docs/captures/). La maquette d'origine (thèmes clair et mixte, verrouillage, polkit, extinction…) est dans [`design/`](design/).

## Installation

Fedora avec Niri 25.11 ou plus récent, ou Hyprland 0.55 ou plus récent (config en Lua).

```bash
git clone https://github.com/mj42584/shell-fedora-niri ~/.config/quickshell/shell-fedora-niri
~/.config/quickshell/shell-fedora-niri/install.sh
```

Le script installe les paquets (dnf), branche matugen, met la lune dans `~/Pictures/Wallpapers`,
prépare Papirus pour les dossiers colorés et ajoute deux `include` à la fin de `~/.config/niri/config.kdl`
(avec une sauvegarde). Il ne supprime rien : il liste les lignes de l'ancien shell (waybar, mako…) à retirer.
Se déconnecter puis se reconnecter.

Pour tout faire à la main : [`docs/niri.md`](docs/niri.md), ou [`docs/hyprland.md`](docs/hyprland.md) sous Hyprland. Raccourcis et démarrage : [`niri/shell-fedora-niri.kdl`](niri/shell-fedora-niri.kdl).

## Réglages

`~/.config/shell-fedora-niri/config.json` : barre ou pastille, thème, accent, dossier des fonds, commandes
(paramètres, éclairage nocturne, terminal). Commandes IPC : `qs -c shell-fedora-niri ipc show`.

## Pour aller plus loin

- [`CLAUDE.md`](CLAUDE.md) : la spécification complète (mesures, couleurs, comportements).
- [`docs/tests.md`](docs/tests.md) : la checklist de test.
- [`matugen/README.md`](matugen/README.md) : les couleurs du fond d'écran.
- [`design/`](design/) : la maquette de référence et ses planches.
