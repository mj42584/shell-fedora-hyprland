<div align="center">

# 🌙 shell-fedora-niri

**Un shell de bureau pour [Niri](https://github.com/YaLTeR/niri) sur Fedora, écrit en [Quickshell](https://quickshell.org) (QML).**
La structure et le comportement de GNOME, en panneaux opaques, sans rien d'autre à l'écran.

![Bureau sombre avec le centre de contrôle ouvert](design/captures/Main.png)

</div>

> **État : tout est codé, les tests sur un vrai PC commencent.** Les images viennent de la
> [maquette](https://claude.ai/artifact/TGtSowpXGjhxfunEod16j6), qui sert de référence au code.

## Ce qu'il y a dedans

- **Barre de 28 px** : espaces de travail en points, date et heure, pilule Wi-Fi / son / batterie.
- **Ou une pastille** : clic droit sur l'heure, la barre devient une pastille centrée qui s'étire en panneau (Notifications / Réglages).
- **Centre de contrôle** à la GNOME : curseurs, tuiles, sous-pages Wi-Fi, Bluetooth, énergie, son, extinction.
- **Notifications** : bulle 5 s puis un point près de l'heure ; les urgentes restent tant que le problème dure.
- **Lanceur** (`Super+D`) : applis et fichiers ; tapez « wallpaper » pour changer de fond d'écran (`Ctrl+W`).
- **Plein écran** (`Super+Z` ou clic du milieu sur l'heure) : la barre se cache, revient au bord haut.
- **Verrouillage**, **mot de passe administrateur** (polkit), **OSD** volume / luminosité, **témoins** micro / caméra / écran.
- **Couleurs du fond d'écran** avec matugen : accent, panneaux, bordure de la fenêtre active et dossiers Papirus suivent.
- Trois thèmes (sombre, mixte, clair), plusieurs écrans, navigation au clavier.

<table>
  <tr>
    <td width="50%"><img src="design/captures/Lanceur.png" alt="Lanceur"><br><sub>Lanceur et notification</sub></td>
    <td width="50%"><img src="design/captures/Notifications.png" alt="Notifications et calendrier"><br><sub>Notifications non lues et calendrier</sub></td>
  </tr>
  <tr>
    <td><img src="design/captures/FondEcran.png" alt="Choix du fond d'écran"><br><sub>Fond d'écran depuis le lanceur</sub></td>
    <td><img src="design/captures/Verrouillage.png" alt="Écran de verrouillage"><br><sub>Verrouillage</sub></td>
  </tr>
  <tr>
    <td><img src="design/captures/Bureau-mixte.png" alt="Thème mixte"><br><sub>Thème mixte : shell sombre, fenêtres claires</sub></td>
    <td><img src="design/captures/Bureau-clair.png" alt="Thème clair"><br><sub>Thème clair</sub></td>
  </tr>
</table>

Les autres planches (pastille, plein écran, OSD, polkit, extinction, animations, système visuel) sont dans [`design/captures/`](design/captures/).

## Installation

Fedora avec Niri 25.11 ou plus récent.

```bash
git clone https://github.com/mj42584/shell-fedora-niri ~/.config/quickshell/shell-fedora-niri
~/.config/quickshell/shell-fedora-niri/install.sh
```

Le script installe les paquets (dnf), branche matugen, met la lune dans `~/Pictures/Wallpapers`,
prépare Papirus pour les dossiers colorés et ajoute deux `include` à la fin de `~/.config/niri/config.kdl`
(avec une sauvegarde). Il ne supprime rien : il liste les lignes de l'ancien shell (waybar, mako…) à retirer.
Se déconnecter puis se reconnecter.

Pour tout faire à la main : [`docs/niri.md`](docs/niri.md). Raccourcis et démarrage : [`niri/shell-fedora-niri.kdl`](niri/shell-fedora-niri.kdl).

## Réglages

`~/.config/shell-fedora-niri/config.json` : barre ou pastille, thème, accent, dossier des fonds, commandes
(paramètres, éclairage nocturne, terminal). Commandes IPC : `qs -c shell-fedora-niri ipc show`.

## Pour aller plus loin

- [`CLAUDE.md`](CLAUDE.md) : la spécification complète (mesures, couleurs, comportements).
- [`docs/tests.md`](docs/tests.md) : la checklist de test.
- [`matugen/README.md`](matugen/README.md) : les couleurs du fond d'écran.
- [`design/`](design/) : la maquette et ses captures.
