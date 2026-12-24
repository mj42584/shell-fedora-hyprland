# Mochi sur le bureau

[Mochi Desktop](https://github.com/miflow13/mochi-desktop) (Python, GTK 4, licence MIT) est un petit compagnon animé, prévu d'abord pour GNOME.
Le shell ne l'embarque pas : il s'installe à part, et le shell lui fait sa place (`hyprland/shell-fedora-niri.lua`).

```sh
git clone https://github.com/miflow13/mochi-desktop.git ~/.local/src/mochi-desktop
~/.local/src/mochi-desktop/install.sh     # dans ~/.local ; sudo seulement s'il manque des paquets
```

Il part ensuite avec la session. Pour le lancer tout de suite : `GDK_BACKEND=x11 ~/.local/bin/mochi`.

- **XWayland obligatoire** : sous Wayland, son menu ne sait pas se placer et son déplacement tremble. Le shell pose `GDK_BACKEND=x11` au démarrage
  de la session et dans son `.desktop` (que ses mises à jour réécrivent : après l'une d'elles, le lanceur est corrigé à la session suivante).
- Il est sur tous les espaces, par-dessus les fenêtres, et n'apparaît ni dans le dock, ni dans Alt+Tab, ni dans la recherche de fenêtres.
- Clic droit : son menu. Glisser : le déplacer, la place est gardée. `mochi --reset-position` l'oublie.
- **Ce qui reste propre à GNOME** : réactions à la frappe, à l'appli active et aux fichiers, et ses raccourcis globaux (extension GNOME Shell).
  La musique, la batterie, le réseau et le compagnon d'agents (Claude Code) passent par D-Bus et marchent ici.
- Il cherche ses mises à jour une fois par jour sur GitHub et les propose dans son menu ; `shell-maj` ne s'en occupe pas.
- Le retirer : `mochi-uninstall` (`--purge` pour effacer aussi ses réglages).
