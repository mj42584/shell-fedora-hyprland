# Mochi sur le bureau

[Mochi Desktop](https://github.com/miflow13/mochi-desktop) (Python, GTK 4, licence MIT) est un petit compagnon animé, prévu d'abord pour GNOME.
Le shell ne l'embarque pas : il s'installe à part, et le shell lui fait sa place (`hyprland/shell-fedora-hyprland.lua`).

```sh
git clone https://github.com/miflow13/mochi-desktop.git ~/.local/src/mochi-desktop
~/.local/src/mochi-desktop/install.sh     # dans ~/.local ; sudo seulement s'il manque des paquets
```

Il part ensuite avec la session : se déconnecter puis se reconnecter.

- **XWayland obligatoire** : sous Wayland, son menu ne sait pas se placer et son déplacement tremble. Le shell pose `GDK_BACKEND=x11` au démarrage
  de la session et dans son `.desktop` (que ses mises à jour réécrivent : après l'une d'elles, le lanceur est corrigé à la session suivante).
- Il est sur tous les espaces, par-dessus les fenêtres, et n'apparaît ni dans le dock, ni dans Alt+Tab, ni dans la recherche de fenêtres.
- Clic droit : son menu. Glisser : le déplacer, la place est gardée. `mochi --reset-position` l'oublie.
- **Ses réactions** (frappe, appli active, fichiers, YouTube, changement d'onglet, absence de 2 minutes) viennent d'une extension GNOME Shell.
  Ici `outils/mochi.py` la remplace, sans rien changer à Mochi : il prend le même nom D-Bus et envoie les mêmes signaux. Comme elle, il ne transmet
  que des catégories (« terminal », « navigateur »), jamais un titre, un nom d'appli ou une touche. La musique, la batterie et le réseau n'en ont pas besoin.
- **Verrouillage automatique** : Hyprland compte chaque bulle comme de l'activité. Après 2 minutes sans touche ni mouvement de souris, le script
  dit à Mochi que tu es absent et il se tait : le verrouillage et l'extinction de l'écran arrivent donc jusqu'à 2 minutes plus tard que réglé.
- `Ctrl+Alt+E` : ses émotes. `Ctrl+Alt+Maj+M` : ses réglages de développeur.
- Il cherche ses mises à jour une fois par jour sur GitHub et les propose dans son menu ; `shell-maj` ne s'en occupe pas.
- Le retirer : `mochi-uninstall` (`--purge` pour effacer aussi ses réglages).
