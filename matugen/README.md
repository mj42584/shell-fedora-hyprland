# Couleurs depuis le fond d'écran (matugen)

Le shell lit `~/.config/shell-fedora-hyprland/couleurs.json` et le recharge dès qu'il change.
Sans ce fichier, il garde les couleurs par défaut de `Theme.qml`.

Ajouter dans `~/.config/matugen/config.toml` :

```toml
[templates.shell-fedora-hyprland]
input_path = '~/.config/quickshell/shell-fedora-hyprland/matugen/quickshell.json'
output_path = '~/.config/shell-fedora-hyprland/couleurs.json'
```

Le choix d'un fond dans le lanceur (rubrique Wallpaper, `Ctrl+W`) lance lui-même `matugen image --source-color-index 0 <fond>` à chaque changement
(commande réglable : `commandeCouleurs` dans `config.json`, `[]` pour ne rien lancer).
Le shell dessine le fond : si la config matugen pose aussi le fond (`[config.wallpaper]`, swww, swaybg), retirer cette partie.

Ce que le modèle remplace :

| Token | Couleur matugen |
|---|---|
| Accent (et urgent) | `primary` du schéma clair, assez foncé pour du texte blanc |
| Texte sur l'accent | `on_primary` du schéma clair |
| Panneaux, barre et pastille, sombre et mixte | `surface_container` du schéma sombre |
| Panneaux, barre et pastille, clair | `surface_container` du schéma clair |

Le texte, les témoins, l'erreur et la pastille restent ceux de `Theme.qml`.
