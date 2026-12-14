# Couleurs depuis le fond d'écran (matugen)

Le shell lit `~/.config/shell-fedora-niri/couleurs.json` et le recharge dès qu'il change.
Sans ce fichier, il garde les couleurs par défaut de `Theme.qml`.

Ajouter dans `~/.config/matugen/config.toml` :

```toml
[templates.shell-fedora-niri]
input_path = '~/.config/quickshell/shell-fedora-niri/matugen/quickshell.json'
output_path = '~/.config/shell-fedora-niri/couleurs.json'
```

Puis relancer matugen comme d'habitude (par exemple `matugen image ~/Images/fond.jpg`).

Ce que le modèle remplace :

| Token | Couleur matugen |
|---|---|
| Accent (et urgent) | `primary` du schéma clair, assez foncé pour du texte blanc |
| Texte sur l'accent | `on_primary` du schéma clair |
| Barre, sombre et mixte | `surface_container_lowest` du schéma sombre |
| Panneaux, sombre et mixte | `surface_container` du schéma sombre |
| Barre, clair | `surface_container_low` du schéma clair |
| Panneaux, clair | `surface_container` du schéma clair |

Le texte, les témoins, l'erreur et la pastille restent ceux de `Theme.qml`.
