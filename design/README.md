# Maquette

La maquette de référence est l'artifact **[Shell Niri — proposition de design](https://claude.ai/artifact/TGtSowpXGjhxfunEod16j6)** (captures refaites le 15 déc. 2026).
C'est elle qui fait foi ; ce dossier en garde une copie dans le dépôt.

- `captures/` : une image de chaque planche, rendue à sa taille réelle (1440×900 pour les bureaux).
- `maquette/` : les sources des planches (`*.dc.html`) et la disposition du canevas (`canvas.json`).
  Elles ont besoin de l'éditeur de l'artifact pour s'afficher : ouvrez-les plutôt via le lien ci-dessus.
  Les adresses `/_blob/…` désignent les fichiers téléversés dans l'artifact (polices Adwaita, icônes Papirus, fond d'écran).
- `fond-lune.jpg` : le fond d'écran de la maquette (1920×1080).

| Planche | Fichier |
|---|---|
| Bureau + centre de contrôle · sombre | `Main` |
| Centre de contrôle (composant, comme GNOME) | `Centre-controle` (pas de capture : composant seul) |
| Lanceur + notification · sombre | `Lanceur` |
| Système visuel | `Styles` |
| Bureau + centre de contrôle · mixte / clair | `Bureau-mixte`, `Bureau-clair` |
| Lanceur + notification · mixte / clair | `Lanceur-mixte`, `Lanceur-clair` |
| Lanceur · champ vide | `Lanceur-vide` |
| Écran de verrouillage | `Verrouillage` |
| OSD volume sur le bureau · états et thèmes · composant | `Osd-bureau`, `Osd-etats`, `Osd` |
| Notifications non lues + calendrier | `Notifications` |
| Notifications · normale et urgente | `Notif-types` |
| Variante pastille : clic = centre de contrôle | `Barre-ilots` |
| Animation : barre complète → pastille | `Barre-morph` |
| Animations des autres éléments | `Animations` |
| Mot de passe administrateur (polkit) | `Authentification` |
| Éteindre ou redémarrer | `Eteindre` |
| Mode plein écran (`Super+Z`) | `Plein-ecran` |
| Capture d'écran (`Impr. écran`) | `Capture` (pas encore d'image dans `captures/`) |
| Lanceur · rubrique Wallpaper · sombre / clair | `FondEcran`, `FondEcran-clair` |
| Lecteur multimédia (MPRIS) · bureau, puis états, pastille, touches média | `Lecteur`, `Lecteur-etats` (pas encore d'image dans `captures/`) |
