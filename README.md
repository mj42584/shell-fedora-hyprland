<div align="center">

# 🌙 shell-fedora-niri

**Un shell de bureau sobre pour [Niri](https://github.com/YaLTeR/niri) sur Fedora, écrit en [Quickshell](https://quickshell.org) (QML).**

La structure et le comportement de GNOME, des panneaux opaques, et rien d'autre que l'indispensable à l'écran.

![Fedora](https://img.shields.io/badge/Fedora-Everything-51A2DA?logo=fedora&logoColor=white)
![Niri](https://img.shields.io/badge/compositeur-Niri-3F6C7F)
![Quickshell](https://img.shields.io/badge/Quickshell-QML%20%2F%20Qt%206-41CD52?logo=qt&logoColor=white)
![État](https://img.shields.io/badge/%C3%A9tat-premiers%20tests-BB4F4F)

![Bureau sombre avec le centre de contrôle ouvert](design/captures/Main.png)

</div>

---

## Sommaire

- [Aperçu](#aperçu)
- [Principes de design](#principes-de-design)
- [Les éléments du shell](#les-éléments-du-shell)
- [Tokens](#tokens)
- [Logiciels requis](#logiciels-requis)
- [Feuille de route](#feuille-de-route)
- [Organisation du dépôt](#organisation-du-dépôt)

## Aperçu

> La maquette est **validée** (14 déc. 2026) et tout le shell est codé (étapes 3 à 8) ; il reste à le tester sur le PC.
> La maquette fait foi. Installation : [`docs/niri.md`](docs/niri.md) ; tests : [`docs/tests.md`](docs/tests.md).
> Maquette interactive : **[Shell Niri — proposition de design](https://claude.ai/artifact/TGtSowpXGjhxfunEod16j6)**

<table>
  <tr>
    <td width="50%"><img src="design/captures/Lanceur.png" alt="Lanceur avec résultats et une notification"><br><sub><b>Lanceur</b> : résultats groupés, ligne active en accent</sub></td>
    <td width="50%"><img src="design/captures/Notifications.png" alt="Notifications non lues et calendrier"><br><sub><b>Notifications non lues</b> et calendrier, sous l'heure</sub></td>
  </tr>
  <tr>
    <td><img src="design/captures/Verrouillage.png" alt="Écran de verrouillage"><br><sub><b>Verrouillage</b> (<code>WlSessionLock</code>)</sub></td>
    <td><img src="design/captures/Barre-ilots.png" alt="Mode pastille"><br><sub><b>Mode pastille</b> : l'heure, le témoin, le point de notification</sub></td>
  </tr>
  <tr>
    <td><img src="design/captures/Bureau-mixte.png" alt="Thème mixte"><br><sub>Thème <b>mixte</b> : shell sombre, fenêtres claires</sub></td>
    <td><img src="design/captures/Bureau-clair.png" alt="Thème clair"><br><sub>Thème <b>clair</b> : shell crème</sub></td>
  </tr>
  <tr>
    <td><img src="design/captures/Authentification.png" alt="Mot de passe administrateur"><br><sub><b>Mot de passe administrateur</b> (agent polkit)</sub></td>
    <td><img src="design/captures/Eteindre.png" alt="Dialogue d'extinction"><br><sub><b>Éteindre</b> : confirmation comme GNOME</sub></td>
  </tr>
</table>

Toutes les planches (OSD, types de notifications, animations, système visuel…) sont dans [`design/captures/`](design/captures/).

## Principes de design

- **Comme GNOME, en opaque.** Même structure, mêmes comportements, mais aucun verre ni flou. Quand un comportement n'est pas précisé : faire comme GNOME.
- **L'indispensable seulement.** Pas de dock, pas d'icônes d'applis dans la barre, pas de widgets de bureau. Niri fournit déjà la vue d'ensemble.
- **Un seul accent.** Le corail `#BB4F4F` sert aussi pour l'urgent : pas de rouge à part.
- **Trois thèmes.** Sombre, mixte (shell identique au sombre, fenêtres claires, comme GNOME) et clair (shell crème).
- **Deux formes de barre.** Barre complète de 28 px, ou une pastille centrée qui s'étire en panneau (Notifications / Réglages). Mode plein écran avec `Super+Z`.
- **Mouvement mesuré.** Ouvrir en 250 ms, fermer en 150 ms ; la pastille suit un ressort (raideur 170, amortissement 20).
- **Clavier d'abord.** Anneau d'accent de 2 px en navigation clavier, jamais au clic.
- **Multi-écrans.** Une barre par écran ; bulles et OSD sur l'écran qui a le focus Niri.

![Système visuel](design/captures/Styles.png)

## Les éléments du shell

| Élément | En bref |
|---|---|
| **Barre complète** | 28 px. Espaces de travail en points à gauche, date + heure + témoin au centre, pilule Wi-Fi / son / batterie à droite. Clic : le panneau s'ouvre ; clic droit sur l'heure : pastille ; clic du milieu : plein écran. |
| **Pastille** | Variante sans barre : l'heure, le témoin et le point de notification. Au clic, elle s'étire en panneau à deux onglets ; clic droit : retour à la barre ; clic du milieu : plein écran. |
| **Centre de contrôle** | Les réglages rapides de GNOME, à l'identique (400 px) : ligne système (batterie, Capture, Paramètres, Verrouiller, Éteindre), curseurs fins volume / micro / luminosité, grille de boutons pilule (Wi-Fi, Bluetooth, Énergie, Éclairage nocturne, Style sombre, Ne pas déranger, Mode avion). Les flèches ouvrent des sous-pages qui remplacent le panneau. |
| **Notifications** | Bulle 5 s puis point accent ; les non lues sont listées sous l'heure. Une urgente reste affichée tant que le problème n'est pas réglé. |
| **Témoins de confidentialité** | Icône orange (micro, caméra, partage d'écran) à côté de l'heure. |
| **Lanceur** | Panneau de 640 px, résultats Applications et Fichiers, aide clavier en pied. |
| **OSD** | Pilule 320×56 en bas au centre pour le volume et la luminosité. |
| **Verrouillage** | Heure en 120 px, avatar, champ mot de passe en pilule. |
| **Mot de passe administrateur** | Dialogue polkit sur la même base que le verrouillage. |
| **Éteindre / Redémarrer** | Écran assombri, dialogue de 400 px, compte à rebours de 60 s. |

La description complète, avec les mesures, est dans [`CLAUDE.md`](CLAUDE.md).

## Tokens

Ils vivront dans un singleton `Theme.qml`.

| Token | Sombre et mixte | Clair |
|---|---|---|
| Barre | `#0B1216` | `#F5F0E7` + bordure noire 8 % |
| Panneaux | `#18232B` + bordure blanche 10 % | `#F5F0E7` + bordure noire 8 % |
| Pastille | `#000000` | `#FFFFFF` |
| Texte | blanc 92 % / 72 % / 60 % | noir 87 % / 60 % |
| Inactif | blanc 8 % | noir 6 % |
| Accent et urgent | `#BB4F4F` (options `#3F6C7F`, `#3584E4`, `#94652A`) | idem |
| Témoins | `#FFA348` sur orange 18 % | `#C64600` sur orange 14 % |
| Erreur mot de passe | `#FF7B72` | `#C01C28` |
| Ombre panneau | `0 20 50` noir 45 % | `0 20 50` noir 18 % |

| Famille | Valeurs |
|---|---|
| Police | **Adwaita Sans** 400 et 600, **Adwaita Mono** |
| Tailles | 120 · 28 · 18 · 15 · 13 · 12 |
| Arrondis | 10 · 12 · 16 · 20 · 24 (menus) · 28 (centre de contrôle) · pilule |
| Espacements | grille de 4 px : 4 · 8 · 12 · 16 · 24 |
| Hauteurs | barre et pastille 32 · centre de contrôle : boutons pilule 48, boutons ronds 36, curseurs fins (piste 4, poignée 20) |
| Fond d'écran | [la lune](design/fond-lune.jpg), couleur de repli `#3F6C7F` |

## Logiciels requis

Sur **Fedora Everything** avec Niri :

| Rôle | Paquet |
|---|---|
| Shell | **Quickshell** (dépôts Fedora officiels, pas besoin de COPR) |
| Toolkit | Qt 6 (tiré par Quickshell ; depuis Qt 6.10 le support Wayland est dans qtbase) |
| Son, témoins micro / caméra / écran | PipeWire + WirePlumber |
| Réseau | NetworkManager |
| Bluetooth | BlueZ |
| Batterie et énergie | UPower, power-profiles-daemon |
| Luminosité | brightnessctl |
| Authentification | polkit |
| Portails | xdg-desktop-portal-gnome |
| Polices | adwaita-fonts (Adwaita Sans et Mono) |
| Icônes | papirus-icon-theme, adwaita-icon-theme ; papirus-folders depuis GitHub |
| Couleurs du fond d'écran | matugen |
| Inactivité (verrouillage à 5 min) | swayidle |
| Éclairage nocturne | gammastep |
| Agent polkit (petit script Python) | python3-gobject, polkit-libs |

```bash
sudo dnf install quickshell pipewire wireplumber NetworkManager bluez upower \
  power-profiles-daemon brightnessctl polkit xdg-desktop-portal-gnome \
  adwaita-sans-fonts adwaita-mono-fonts papirus-icon-theme adwaita-icon-theme \
  matugen swayidle gammastep python3-gobject
```

Facultatif : `qt6-qtimageformats` (fonds d'écran WebP) et `qt6-qt5compat`.

**Dossiers à la couleur d'accent.** Le shell lance `outils/dossiers-accent.py` à chaque changement d'accent : il choisit
la teinte de `papirus-folders` la plus proche (la palette est fixe : rouge pour le corail) et l'applique à Papirus et Papirus-Dark.
Pour éviter sudo, il ne travaille que sur une copie perso du thème, et ne fait rien sans elle :

```sh
mkdir -p ~/.local/bin ~/.local/share/icons
curl -Lo ~/.local/bin/papirus-folders https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders
chmod +x ~/.local/bin/papirus-folders
cp -a /usr/share/icons/Papirus /usr/share/icons/Papirus-Dark ~/.local/share/icons/
```

La copie ne suit plus les mises à jour du paquet : la refaire après une mise à jour de `papirus-icon-theme`
(puis supprimer `~/.cache/shell-fedora-niri/dossiers` pour que la couleur soit réappliquée).

**À retirer**, car le shell les remplace : `waybar`, `mako` / `swaync`, `swaylock`, `swayosd` (OSD), `rofi` (lanceur)
et l'agent polkit de MATE (`mate-polkit`). Penser à retirer aussi leurs lignes `spawn-at-startup` et le raccourci `Mod+D` dans `config.kdl`,
et à faire appeler le verrou du shell par swayidle au lieu de swaylock.

```bash
sudo dnf remove waybar mako swaync swaylock swayosd rofi mate-polkit
```

> **Garder `fuzzel`** tant que l'historique du presse-papiers (`cliphist`, `Mod+Alt+V`) s'en sert.

Installation : cloner le dépôt dans `~/.config/quickshell/shell-fedora-niri`, puis suivre [`docs/niri.md`](docs/niri.md)
(démarrage, lanceur sur `Super+D`, touches volume / luminosité, verrouillage par swayidle).

```kdl
spawn-at-startup "qs" "-c" "shell-fedora-niri"
```

Couleurs du fond d'écran : voir [`matugen/README.md`](matugen/README.md).
Fond d'écran : dessiné par le shell (plus de swaybg). Dans le lanceur, « fond d'écran » ou « wallpaper » liste `~/Pictures/Wallpapers`
(rubrique Wallpaper) et `Ctrl+W` applique la ligne active (dossier : `dossierFonds` dans `config.json`).
Réglages persistés (barre ou pastille, thème, fond, commandes des paramètres…) : `~/.config/shell-fedora-niri/config.json`.

## Feuille de route

- [x] **1. Figer le design** : maquette validée le 14 déc. 2026.
- [x] **2. Base** : `Theme.qml` (tokens, trois thèmes) et lancement avec `qs`.
- [x] **3. Barre classique** : espaces de travail Niri (`niri msg --json event-stream`), horloge, témoin, pilule d'état.
- [x] **4. Centre de contrôle** : réglages rapides façon GNOME (ligne système, curseurs, grille de boutons, menus) (PipeWire, NetworkManager, BlueZ, UPower, power-profiles-daemon).
- [x] **5. Notifications** : normale, urgente persistante, non lues.
- [x] **6. OSD et lanceur** : volume / luminosité, lanceur (`DesktopEntries`) sur un raccourci Niri.
- [x] **7. Pastille** : mode pastille, bascule et animation barre → pastille.
- [x] **8. Finitions** : verrouillage, mot de passe administrateur, témoins de confidentialité, multi-écrans, navigation clavier.
- [ ] **9. Tests sur le PC** : [`docs/tests.md`](docs/tests.md).

## Organisation du dépôt

```
.
├── CLAUDE.md            # spécification complète de l'interface
├── README.md
├── shell.qml            # point d'entrée (qs -c shell-fedora-niri)
├── Theme.qml            # singleton des tokens (trois thèmes, couleurs matugen)
├── Config.qml           # réglages persistés (~/.config/shell-fedora-niri/config.json)
├── services/            # Niri, son, réseau, Bluetooth, énergie, notifications, état de l'interface…
├── composants/          # icônes, boutons, curseur, panneau, champ mot de passe…
├── modules/
│   ├── barre/           # barre complète et pastille (Haut.qml), espaces, pilule d'état
│   ├── centre/          # centre de contrôle (réglages rapides) et ses menus
│   ├── notifs/          # bulles, non lues, calendrier
│   ├── fond/            # fond d'écran (un par écran)
│   ├── osd/  lanceur/  verrou/
│   └── dialogues/       # extinction, mot de passe administrateur (polkit)
├── outils/agent-polkit.py
├── pam/                 # PAM du verrouillage
├── matugen/             # modèle de couleurs
├── docs/                # niri.md (installation), tests.md (checklist)
└── design/
    ├── README.md        # comment lire la maquette exportée
    ├── fond-lune.jpg    # fond d'écran de référence
    ├── captures/        # une image par planche de la maquette
    └── maquette/        # sources des planches (export de l'artifact)
```
