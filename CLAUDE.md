# Shell Quickshell pour Hyprland (Fedora)

Maquette de référence : https://claude.ai/artifact/TGtSowpXGjhxfunEod16j6
Nouvelle maquette validée le 22 déc. 2026 : https://claude.ai/artifact/U6mQoWbEhncx1v3b5v2utu (pastille et plein écran seulement, lanceur en grille,
croix sur les notifications, fenêtre de paramètres, assistant de mise à jour). Codé pour l'instant : l'assistant (17) et la page « Fond d'écran » des paramètres (18) ; le reste suit encore l'ancienne.
Ce fichier décrit l'interface telle qu'elle est dessinée dans la maquette et codée. En cas de doute, la maquette fait foi.

Réponds toujours en français.

## Stack
- Fedora, compositeur **Hyprland** 0.57 (config Lua), shell en **Quickshell 0.2.1** (dépôts Fedora, Qt 6.12), en QML.
- Le dépôt s'appelle `shell-fedora-hyprland`, mais le nom technique reste **`shell-fedora-niri`** partout :
  config Quickshell `~/.config/quickshell/shell-fedora-niri/` (lancée par `qs -c shell-fedora-niri`), réglages `~/.config/shell-fedora-niri/config.json`,
  (le dossier de la config peut porter un autre nom : sur le PC de mj c'est `shell-fedora-hyprland`, lancé par `qs -c shell-fedora-hyprland` ;
  un script ne doit donc pas l'écrire en dur, voir `config_qs` dans `outils/maj.py`),
  état `~/.local/state/shell-fedora-niri/`, espaces de noms des couches, fichiers du greeter. Niri n'est plus géré.
- Hyprland par le module natif `Quickshell.Hyprland` (`services/Hypr.qml`, derrière la façade `services/Compositeur.qml`).
  Démarrage et raccourcis dans `~/.config/hypr/hyprland.lua` (`hl.on("hyprland.start", …)`), qui charge `hyprland/shell-fedora-niri.lua` ; voir `docs/hyprland.md`.
- Services : Pipewire (son, témoins micro/caméra/écran), NetworkManager (par `nmcli` et `nmcli monitor` : Quickshell 0.2 n'a pas de module réseau,
  passer à `Quickshell.Networking` avec la 0.3), Bluetooth, UPower + power-profiles-daemon, notifications freedesktop (avec le niveau d'urgence),
  verrouillage `WlSessionLock`. Le mot de passe administrateur est demandé par `hyprpolkitagent`, pas par le shell.

## Décisions
- **Barre ou pastille** : le choix est enregistré dans `config.json` ; un clic droit sur l'heure (barre) ou sur la pastille passe de l'une à l'autre.
- **Raccourcis Hyprland** : `Super+D` lanceur, `Super+V` presse-papiers, `Super+Z` plein écran, `Impr. écran` capture, `Super+O` vue d'ensemble.
  Le centre de contrôle s'ouvre à la souris. Pas encore de raccourci pour la bascule barre / pastille ni pour le verrouillage.
- **Verrouillage automatique** après 5 minutes d'inactivité.
- **Couleurs du fond d'écran** : le shell suit la palette de matugen ; les tokens ci-dessous sont les valeurs par défaut quand aucune palette n'est générée.
- Pas d'icônes d'applis dans la barre, pas de widgets de bureau.

## Principe
La structure et le comportement de GNOME, avec des panneaux **opaques** (pas de verre ni de flou).
Quand un comportement n'est pas précisé ici : faire comme GNOME.

## Thèmes
Trois thèmes. Le bouton « Style sombre » du centre de contrôle passe de Sombre à Mixte ; Clair se choisit dans les paramètres (comme GNOME).
- **Sombre** : shell sombre, fenêtres sombres.
- **Mixte** : shell **identique** au sombre, fenêtres claires.
- **Clair** : shell crème, fenêtres claires.

## Tokens (singleton `Theme.qml`)
| Token | Sombre et mixte | Clair |
|---|---|---|
| Panneaux (barre, pastille, centre de contrôle, calendrier, lanceur, dialogues, OSD, dock) | `#18232B` + bordure blanche 10 % | `#F5F0E7` + bordure noire 8 % |
| Zones de la barre (survol / panneau ouvert) | blanc 10 % / 16 % | noir 6 % / 8 % |
| Fenêtres | `#1B1C21` / `#15161A` (mixte : clair) | `#FFFFFF` / `#FAFAFB` |
| Texte | blanc 92 % ; secondaire 72 % ; discret 60 % | noir 87 % ; secondaire 60 % |
| Inactif (tuiles, pistes) | blanc 8 % | noir 6 % |
| Accent (un seul) | `#BB4F4F` corail ; options `#3F6C7F`, `#3584E4`, `#94652A` | idem |
| Urgent | **= accent** (pas de rouge à part) | idem |
| Témoins de confidentialité | `#FFA348` sur fond orange 18 % | `#C64600` sur fond orange 14 % |
| Erreur mot de passe | `#FF7B72` | `#C01C28` |
| Ombre panneau | `0 20 50 noir 45 %` | `0 20 50 noir 18 %` |

- Police : **Adwaita Sans** (400 et 600), **Adwaita Mono** pour le terminal. Tailles : 120 (heure de l'écran de connexion), 28 (titre/heure), 18 (titre de dialogue), 15 (libellé), 13 (courant, barre), 12 (secondaire).
- Arrondis : 12 (fenêtres), 16 (blocs, sous-menus), 20 (panneaux, pastille ouverte, bulles, dialogues, dock), 14 pour le centre de contrôle (voir 4),
  pilule (boutons du centre de contrôle, pilule d'état, pastille, champs, curseurs, interrupteurs, points).
  **Concentriques, à la Apple** : un élément posé dans un autre a pour rayon celui du contenant moins la marge qui les sépare
  (`Theme.interieur(exterieur, marge)`, 4 au minimum) : lignes des sous-pages, du lanceur et des menus, cartes et blocs dans les panneaux,
  boutons des dialogues. Aucun rayon écrit en dur : tout passe par `Theme.arrondi` ou une demi-hauteur.
- Espacements : grille de 4 px (4, 8, 12, 16, 24). Hauteurs : barre 28, pastille 32 ; 8 px entre la barre (ou la pastille) et les fenêtres, 8 px au-dessus de la pastille.
  L'écart compte les gaps de Hyprland (`gaps_out` + `border_size`, lus dans `hyprland.lua`).
- Fond d'écran : la lune (`design/fond-lune.jpg`), couleur de repli `#3F6C7F`.

## Éléments
1. **Barre complète** (28 px) : à gauche les espaces de travail en points (l'actif s'étire en pilule 22×8 ;
   au changement d'espace, l'ancienne pilule rétrécit pendant que la nouvelle s'étire, pendant l'animation du compositeur) ;
   au centre date + heure, le témoin de confidentialité, la tasse quand l'anti-veille est actif, puis le point de notification (ou la cloche barrée en Ne pas déranger) ;
   à droite une pilule Wi-Fi / son / batterie avec le pourcentage.
   Chaque zone (espaces, heure, pilule) prend un fond en pilule au survol, comme GNOME, et le garde tant que son panneau est ouvert.
   **Survol et clic** : 400 ms de survol sur la pilule → centre de contrôle ; sur l'heure → notifications non lues + calendrier ;
   sur la pastille → son panneau. Ouvert au survol, le panneau se referme 300 ms après que la souris a quitté la zone et le panneau,
   et ne prend le clavier qu'au premier clic ; un clic sur la zone le garde ouvert.
   Le clic gauche ouvre aussi directement ; un second clic, un clic à côté ou Échap referme. Après une bascule barre ↔ pastille,
   rien ne se rouvre au survol tant que la souris n'a pas quitté la zone.
   Clic droit sur l'heure → pastille (un panneau ouvert se ferme d'abord). Clic du milieu (molette, ou tap à trois doigts) sur l'heure → plein écran, ou sortie.
2. **Mode pastille** (`modules/barre/PanneauPastille.qml`) : pas de barre ni d'espaces de travail. Une pastille centrée en haut qui ne montre que l'heure,
   le témoin de confidentialité, la tasse de l'anti-veille et le point de notification (ou la cloche barrée) ;
   sa largeur s'adapte (64 px, +21 pour le témoin, +22 pour la tasse, +24 pour le point, +22 pour la cloche).
   Clic gauche : la pastille **s'étire en panneau** (même boîte, 400 px, ressort), à **pages verticales** comme le centre de contrôle de l'iPhone
   (planche « Pastille ouverte : en-tête fixe, pages verticales aimantées ») :
   - **En-tête fixe**, hors du défilement : batterie (vers Mode d'alimentation) | date + heure et les icônes de la pastille | ⚙ (paramètres du shell, 18) et ⏻ qui ouvre un menu
     (Verrouiller, Mettre en veille, Redémarrer…, Éteindre…, Se déconnecter…). Ouverte, la pastille grandit de 4 px vers le haut (à 4 px du bord) :
     l'heure ne glisse qu'à l'horizontale ; batterie et ⏻ (32 px) sont à 4 px du haut et du bord, concentriques avec le coin.
     À l'ouverture les icônes glissent depuis la pastille au rythme du ressort, puis, l'heure en place (450 ms), la date arrive en glissant de 8 px
     vers la gauche avec un fondu (250 ms) ; elle repart de même à la fermeture. Un clic sur l'heure referme.
   - Dessous, une page à la fois (`Etat.panneau`) : 1 **Notifications** (non lues + calendrier, sans la carte du lecteur ni barre de défilement : fondu en haut et en bas),
     2 **Réglages** (le centre de contrôle sans sa ligne système), 3 **Lecture** (le lecteur en grand, seulement s'il y a un lecteur MPRIS).
   - Points verticaux dans la marge droite, l'actif s'étire en pilule 6×18 ; un clic y va.
   - **Aimantation** : la molette ou les deux doigts font suivre le contenu, puis il se cale sur une page avec un léger rebond (600 ms, ~1,5 %) ;
     petit geste (50 à 360 px) = 1 page, grand geste = 2 ; résistance aux extrémités. Une liste qui peut encore défiler défile d'abord ; ↑ ↓, Pg préc. / Pg suiv.
   - Dans une **sous-page des Réglages**, pas de changement de page (molette, glissement, flèches) et les points s'effacent.
   - **Page à l'ouverture** (`Etat.pageAuto`) : urgence → Notifications ; nouvelles depuis la dernière ouverture → Notifications ; un morceau en lecture → Lecture ;
     rouverte dans les 30 s → la dernière page vue ; sinon Réglages. Les non lues déjà vues ne comptent pas.
   - La hauteur suit la page au ressort, sans espace vide.
   Un clic à côté ou Échap la referme (Échap ferme d'abord le menu ⏻ ou la sous-page). Clic droit → barre complète (le panneau se ferme d'abord) ;
   clic du milieu → plein écran. En mode pastille, le centre de contrôle de droite est désactivé.
3. **Bascule barre / pastille et plein écran** : l'animation barre → pastille garde un écart constant et les fenêtres suivent (planche « Animation : barre complète → pastille »).
   **Plein écran** (`Super+Z`, ou clic du milieu sur l'heure / la pastille ; non enregistré ; planche « Mode plein écran ») : ni barre ni pastille,
   les fenêtres prennent la place ; la souris au bord haut fait revenir la barre (ou la pastille), qui repousse les fenêtres, puis repart 400 ms après la sortie.
   Bulles et OSD restent visibles. La barre part et revient au rythme des fenêtres (250 ms sans rebond), pas avec le ressort de la pastille.
   Au démarrage de la session, la barre (ou la pastille) descend depuis le haut de la même façon, et les fenêtres avec elle.
4. **Centre de contrôle = réglages rapides de GNOME, à l'identique** (gnome-shell `panel.js`, `quickSettings.js`, `status/system.js`, `_quick-settings.scss`) :
   - Panneau 400 px, marge 18, en haut à droite ; arrondi = coin des fenêtres + bordure de Hyprland (il se pose au même retrait que la bordure, qui sinon dépasse du coin).
     Ordre : ligne système, curseurs, grille de boutons.
   - Ligne système : à gauche la batterie (« 78 % », vers les paramètres d'alimentation) ; à droite Capture d'écran, Paramètres, Verrouiller, Éteindre (boutons ronds 36 px).
     Éteindre ouvre la sous-page : Mettre en veille, Redémarrer…, Éteindre…, Se déconnecter….
   - Curseurs fins (piste 4 px remplie en accent, poignée ronde 20 px) : volume (bouton muet à gauche, flèche → sous-page Sortie son à droite),
     micro (seulement quand une appli l'utilise), luminosité.
   - Grille 2 colonnes, écart 12, boutons pilule 48 px (icône 16, titre en gras, sous-titre) ; coché = fond accent, partie flèche un peu plus claire, séparateur 1 px.
     Dans l'ordre (8 tuiles) : Wi-Fi, Bluetooth, **Énergie** (sous-titre Performance / Équilibré / Économie, coché hors Équilibré),
     Éclairage nocturne, Style sombre (coché = Sombre, décoché = Mixte), Ne pas déranger, Mode avion,
     **Anti-veille** (comme Caffeine : ni verrouillage ni veille automatiques ; sous-titre = temps restant ; sa flèche ouvre les durées :
     jusqu'à désactivation, 30 min, 1 h, 2 h ; choisir une durée la coche et reste sur la sous-page ; non enregistré).
   - **Sous-pages (écart assumé avec GNOME, façon Windows 11)** : la flèche de Wi-Fi, Bluetooth, Énergie, Anti-veille, Sortie son, et le bouton Éteindre
     ouvrent une sous-page qui remplace tout le contenu du panneau, au rythme de GNOME : la vue affichée s'efface (150 ms),
     le panneau prend la nouvelle hauteur (200 ms), puis l'autre vue apparaît en fondu (150 ms) ; aucun glissement ni zoom ; pareil au retour.
     Hauteur : au plus celle de la vue principale, réduite au contenu quand il est plus court ; au-delà, la liste défile.
     En-tête : retour ‹ + titre 20 px + interrupteur (si la tuile en a un) ; liste défilante (lignes 40 px, l'élément actif en tête, coché,
     barre de défilement) ; en pied, séparateur + « Paramètres … ». Retour par ‹ ou Échap. Pareil dans la page Réglages de la pastille.
   - La limite de charge à 80 % n'est pas ici (elle est dans les paramètres d'alimentation, comme GNOME).
5. **Dialogues** (comme GNOME) : écran assombri à 50 %, dialogue centré 400 px.
   Extinction : « Éteindre » / « Le système va s'éteindre automatiquement dans 60 secondes. » avec Annuler et Éteindre (accent) ; même dialogue pour Redémarrer.
   Mot de passe d'un réseau Wi-Fi protégé : même composition, champ en pilule.
6. **Lanceur** : panneau centré 640 px, champ 64 px. Champ vide : seulement le champ. Avec une requête : résultats groupés
   (Applications, Fichiers), défilants (360 px max, barre de défilement), ligne active = accent, aide clavier en pied.
   **Fond d'écran** : taper « fond d'écran » ou « wallpaper » ajoute une rubrique **Wallpaper** sous Fichiers, avec le contenu de `~/Pictures/Wallpapers`
   (miniature à la place de l'icône, « Fond d'écran actuel » en sous-titre). ↵ ouvre l'image ; **Ctrl+W** en fait le fond d'écran, le lanceur reste ouvert
   (aide en pied seulement sur une ligne Wallpaper), puis `matugen image` recolore. Le fond est dessiné par le shell (`modules/fond/Fond.qml`, fondu au changement).
   Dossier et commande dans `config.json`.
7. **Notifications** :
   - Normale : bulle 360 px en haut à droite (16 px sous la barre ; 16 px sous le bord en pastille et en plein écran) pendant 5 s, puis elle part vers la droite
     et un point accent apparaît (barre ou pastille). Les non lues sont gardées et listées dans le panneau sous l'heure (défilement).
   - **Urgente** (ex. batterie 5 %) : bulle sur fond accent en haut à droite, qui **reste tant que le problème n'est pas réglé**
     (jusqu'au branchement du chargeur), en barre complète comme en pastille. Pas de bouton Ignorer ; action « Activer l'économie d'énergie ».
8. **Témoins de confidentialité** (comme GNOME) : icône orange (micro, caméra ou partage d'écran) entre l'heure et le point de notification.
9. **OSD** volume / luminosité : pilule 320×56 en bas au centre, icône + jauge.
10. **Verrouillage épuré** (`WlSessionLock` ; planche « Verrouillage épuré » ; `modules/verrou/EcranVerrou.qml`) : **le fond d'écran seul**,
    ni heure ni notifications (sur un PC, le verrouillage vient de l'inactivité, on ne s'en sert pas pour lire).
    Souris (un vrai mouvement, pas ceux envoyés à l'apparition) ou touche : la pastille descend à sa place (8 px du haut) au ressort, avec un cadenas (Papirus `changes-prevent`) ;
    la première touche compte déjà. En saisie, un point par caractère (8 px, écart 6, 16 au plus) remplace le cadenas : la pastille s'élargit **d'abord**
    (180 ms, sans rebond, vitesse gardée en frappe rapide), **puis** le point apparaît en fondu (150 ms) ; effacé, il part tout de suite.
    À droite, un **œil** (`view-reveal` / `view-conceal`) affiche le mot de passe en clair (Adwaita Mono, la largeur suit le texte) ou le masque.
    Flèche Verr. Maj avant l'œil (état du clavier principal par `hyprctl devices -j`, relu au relâchement de la touche) ; sa place s'ouvre avec la largeur, puis elle arrive en fondu.
    Erreur : vibration 400 ms, points à l'accent d'un coup, puis effacés (800 ms) et le cadenas revient. Succès : le cadenas s'ouvre (350 ms), puis on déverrouille.
    10 s sans rien, ou Échap : la pastille remonte et le champ se vide. Seul texte possible : PAM inutilisable, sous la pastille. Pas de bouton Éteindre.
    **Entrée et sortie** : bouton Verrouiller ou inactivité (`Etat.verrouiller()`) → un panneau ouvert se referme d'abord, puis la barre (ou la pastille) remonte
    et le fond d'écran recouvre les fenêtres en fondu (250 ms, dans la surface du haut, sous la barre, décodé dès le démarrage ; la place réservée ne bouge pas),
    puis on verrouille sur le même fond (décodé avant la première image : pas d'aplat). Au déverrouillage, ce voile s'efface et la barre redescend ;
    en pastille, la pastille est déjà en place. L'IPC `verrou verrouiller` (signal lock, avant la veille) verrouille tout de suite, sans animation.
11. **Presse-papiers, émojis et caractères** (`Super+V`, comme Win+V de Windows 11 et l'extension Glyphous ; planche « Presse-papiers ») :
    panneau centré 400×520, onglets segmentés « Presse-papiers », « Émojis », « Caractères » (Ctrl+Tab), champ de recherche en pilule.
    - Presse-papiers : historique de **cliphist** (le plus récent en haut, images en miniature), cartes dont l'active est en accent ;
      épingler (Ctrl+P, gardé dans `~/.local/state/shell-fedora-niri/`, survit à « Tout effacer »), supprimer (Suppr), « Tout effacer » en pied.
    - Émojis : grille 8 colonnes, catégories en haut (Récents puis les 9 groupes Unicode, Tab pour passer à la suivante), bouton de ton de peau ;
      noms et mots-clés **en français** (CLDR), nom de l'émoji actif en pied. Caractères : même grille (ponctuation, devises, latin, grec,
      flèches, maths, nombres, formes, technique), recherche par nom anglais ou `U+…`.
    - ↵ ou clic : le panneau se ferme et le contenu est collé / inséré dans la fenêtre active (`wtype`) ; Ctrl+C copie seulement.
      Données : `outils/glyphes.py` (paquets `unicode-emoji`, `cldr-emoji-annotation`), police `google-noto-color-emoji-fonts`.
12. **Capture d'écran** (comme GNOME, disposition de Windows 11) : `Impr. écran` ou le bouton Capture du centre de contrôle.
    Zone : écran assombri à 50 % autour d'une zone **modifiable** (cadre blanc, poignées aux coins ; un bord ou un coin redimensionne,
    l'intérieur déplace, ailleurs on trace une nouvelle zone ; gardée d'une fois sur l'autre). Écran : cadre blanc autour de l'écran.
    Barre d'outils en pilule sur une ligne, en bas au centre (64 px du bord, boutons 40, marge 8) :
    Image | Vidéo (segmenté) · Zone / Écran / Fenêtre (segmenté, icônes seules) · en image Texte, pipette, pointeur ; en vidéo micro, son du PC ·
    bouton accent « Capturer » (ou « Démarrer ») · fermer. Coché = accent ; séparateurs 1×24. Fenêtre seulement en image ; Texte pas sur une fenêtre.
    Clavier : ← / →, V (vidéo), T (copier le texte), C (pipette), P (pointeur), Entrée, Échap.
    Image : `outils/capture.sh` (grim ; Fenêtre = fenêtre active, par `hyprctl activewindow`) → presse-papiers + Images › Screenshots (`xdg-user-dir`) + notification
    dont le clic ouvre le fichier. Texte : OCR (tesseract, fra + eng) de la zone ou de l'écran → presse-papiers. Pipette : viseur, un clic copie `#rrggbb`.
    Vidéo : `outils/enregistrer.sh` (wf-recorder, micro et / ou son du PC mélangés par pactl) → Vidéos › Screencasts, notification qui ouvre la vidéo ;
    le témoin de partage d'écran s'allume pendant l'enregistrement (`Etat.enregistrementEcran`) ;
    pilule d'enregistrement (point accent qui pulse, durée, arrêt) en bas au centre ; `Impr. écran` arrête aussi.
    Animations : le fond accent des sélecteurs glisse (250 ms) ; éclair blanc sur la zone après une capture réussie (0,8 → 0 en 250 ms) ;
    compte à rebours 3, 2, 1 (120 px, chaque chiffre arrive de 1,4 à 1) avant la vidéo ; la pilule d'enregistrement monte en fondu.
13. **Lecteur multimédia** (comme GNOME ; planches « Lecteur ») : MPRIS natif (`Quickshell.Services.Mpris`, service `Media`).
    Carte « Lecture en cours » en tête du panneau de l'heure, au-dessus des notifications (en pastille : sa page Lecture, voir 2) :
    pochette 56 (ou une note), appli · état, titre en gras, artiste · album, ⏮ (au-delà de 3 s : début du morceau), ⏯ rond accent 40, ⏭ ;
    piste 4 px à l'accent avec les temps (cliquable si le lecteur le permet, cachée sans durée). Lecteur suivi : celui qui joue, sinon le dernier qui a joué.
    Rien dans la barre. Touches média → `qs -c shell-fedora-niri ipc call media basculer|pause|suivant|precedent`.
    Pas encore tranché : note ♪ près de l'heure, OSD du morceau.
14. **Dock** (comme le dock de GNOME ; planches « Dock » et « Lanceur : épingler au dock » ; service `Dock`, module `modules/dock/DockEcran.qml`) :
    un par écran, en bas au centre à 8 px du bord, cases 48 avec icônes 36.
    **Masquage automatique** : les fenêtres vont jusqu'en bas ; la souris au bord bas fait monter le dock (250 ms sans rebond), il repart 400 ms après la sortie,
    et reste tant qu'un menu est ouvert ou que l'espace de travail affiché n'a aucune fenêtre (pas en plein écran).
    Ordre : épinglées | applis ouvertes non épinglées | « Afficher les applications » (ouvre le lanceur en attendant une grille d'applis).
    Points sous l'icône = fenêtres ouvertes (3 au plus) ; appli active = pilule accent 14×4 ; pulsation entre le lancement et la fenêtre ; infobulle avec le nom au survol.
    Clic : lance, ou va à la fenêtre ; sur l'appli active, passe à sa fenêtre suivante (pas de réduction sous Hyprland). Clic du milieu : nouvelle fenêtre.
    Clic droit : fenêtres (point accent sur l'active), actions du `.desktop`, Épingler / Retirer du dock, Infos de l'application (Logiciels), Quitter.
    Fenêtres par `ToplevelManager` (wlr-foreign-toplevel). Épingles dans `~/.local/state/shell-fedora-niri/dock.json`.
    Lanceur : **Ctrl+D** épingle ou retire l'appli de la ligne active (aide en pied), « Dans le dock » sur les lignes épinglées.
    Idées pour plus tard : `docs/dock.md`.
15. **Écran de connexion** (greeter Quickshell pour greetd, à la place de tuigreet) : même composition que l'ancien verrouillage
    (date, heure 120 px, avatar, nom, champ en pilule, erreur ; le champ tremble après un échec, comme GNOME) ; en bas à gauche la session
    (liste des `wayland-sessions`, Hyprland par défaut), en bas à droite Éteindre ; ‹ › quand il y a plusieurs comptes.
    Fondu vers le noir au lancement ; la session en sort en fondu (le fond d'écran du shell part du noir, la barre descend), sans texte entre les deux
    (la sortie de la session va au journal par `systemd-cat -t session`).
    Code dans `greeter/` (config Quickshell à part, `Theme.qml` réduit, toujours sombre ; composants partagés par liens), lancé par greetd
    dans un Hyprland minimal (`greeter/hyprland.lua`, sans `start-hyprland` pour que le secours marche). greetd ne lit pas `~/.config` : le shell recopie accent,
    fond des panneaux, fond d'écran et `~/.face` dans `/etc/greetd/shell-fedora-niri/theme` (`outils/greeter-sync.sh`, depuis `Theme.qml`).
    Dernier compte et dernière session : `/var/lib/greetd/shell-fedora-niri.json`. Installation : `greeter/installer.sh` (`--retour` remet tuigreet) ;
    essai sans rien installer : `outils/essai-greeter.sh` (fenêtre + faux greetd, mot de passe `test`).
    Secours : si Quickshell plante ou sur Ctrl+Alt+Retour arrière, `lancer.sh` repasse sur tuigreet ; si le script ne démarre pas, la commande de greetd passe à tuigreet.
    SELinux : greetd (`xdm_t`) lit `/etc/greetd` mais ne peut pas y exécuter : les scripts vont dans `/usr/local/bin/shell-fedora-niri-greeter*` (`bin_t`).
16. **Vue d'ensemble** : celle de Hyprland (plugin hyprland-scroll-overview, `Super+O`), ouverte aussi par le coin actif en haut à gauche (`modules/coin/Coin.qml`).

17. **Assistant de mise à jour** (planche « L'assistant de mise à jour » de la nouvelle maquette ; service `Maj`, `modules/parametres/PageMaj.qml`, `outils/maj.py`) :
    la page « Mises à jour » des paramètres du shell (« Mises à jour du shell » dans le lanceur, `ipc call maj ouvrir`), **seulement pour le shell et ses briques** : Hyprland, Quickshell, matugen, Papirus.
    Le reste du système se met à jour ailleurs.
    - **Bloquer les briques du shell dans dnf** (en tête) : `dnf versionlock` sur les quatre paquets ; `sudo dnf upgrade` ne les touche plus,
      l'assistant passe outre pour sa seule commande (`disable_excludes`) et le verrou suit la nouvelle version.
    - Avis par version, d'après `outils/briques.json` : testé, pas encore testé, casse le shell (aussi quand cette version a échoué ici).
      **Après avoir testé une nouvelle version sur le PC, l'ajouter à `teste`** (ou mettre `casse`).
    - Trois modes : **Sûr** (testé seulement), **Assisté** (aussi le reste, brique par brique ; ce qui échoue aux tests est retiré tout seul),
      **Tout forcer** (rien n'est retiré ; confirmation). Une case cochée à la main sort des modes.
    - Avant : point de retour (anciens paquets dans `~/.local/state/shell-fedora-niri/paquets`, commit du shell ; 5 au plus). Fedora ne garde que la dernière version
      dans ses dépôts : une brique dont l'ancien paquet est introuvable n'est pas installée, sauf en forçant.
    - Tests : le shell relancé répond, les couleurs sortent de matugen, `Hyprland --verify-config`. Puis résultat, avec « Revenir en arrière ».
    - `outils/maj.py` vit à part de qs, qu'il relance ; état dans `maj.json`. En secours dans un terminal ou un TTY : `shell-maj retour`.
      Un seul mot de passe par mise à jour (pkexec, ou sudo dans un terminal).
    - Alerte quand une nouvelle version sort (vérification chaque jour, chaque semaine ou jamais ; `majVerifier`, `majAlerte` dans `config.json`).
18. **Paramètres du shell** (planche « Paramètres du shell » de la nouvelle maquette ; `modules/parametres/FenetreParametres.qml`) : une fenêtre flottante
    (⚙ de la pastille ouverte, « Paramètres du shell » dans le lanceur, `ipc call parametres ouvrir`), rubriques à gauche (`Etat.parametres` = la rubrique affichée).
    Rubriques codées : Fond d'écran et Mises à jour. **Les autres (couleurs, pastille, dock, lanceur, notifications, verrouillage, connexion, raccourcis) attendent l'accord de mj.**
    - **Fond d'écran** (`PageFond.qml`) : aperçu, « Choisir une image… » (zenity), grille des images du dossier (un clic l'applique, sans quitter la page),
      « Dossier des images », et « Adapter les couleurs au fond » (`couleursAuto` dans `config.json` ; éteint : couleurs par défaut des tokens, matugen n'est plus appelé).

## Mouvement
- Ouvrir : 250 ms ; fermer : 150 ms. Fondu avec 8 px de déplacement au plus, ou échelle depuis 0,96. Les panneaux partent de l'élément cliqué.
- Pastille (largeur, point, pastille → panneau) : ressort raideur 170, amortissement 20 (≈ 2 % de dépassement, ~700 ms).

## Clavier et écrans
- Contour clavier : anneau 2 px couleur accent, décalé de 2 px, uniquement en navigation clavier (jamais au clic).
- Plusieurs écrans : une barre (ou une pastille) par écran ; un panneau s'ouvre sur l'écran où l'on a cliqué ;
  bulles et OSD sur l'écran actif (focus du compositeur).

## Icônes
- Shell : **toutes en Papirus symboliques** (Papirus-Dark en sombre et mixte, Papirus en clair), recolorées dans la couleur du texte
  (composant `Icone`, noms courts du shell traduits en noms Papirus).
- Applications (lanceur 32 px, notifications 40 px, fichiers 24 px) : même thème Papirus, via `IconImage` de `Quickshell.Widgets`.
- Dossiers : couleur de l'accent avec `papirus-folders`, appliquée par `outils/dossiers-accent.py` à chaque changement d'accent
  (teinte Papirus la plus proche ; copie perso de Papirus dans `~/.local/share/icons`, sans sudo).
- La bordure de la fenêtre active prend l'accent (`hyprctl eval`, dans `services/Hypr.qml`).

## Code
- Installation : `install.sh` (paquets, matugen, Papirus, `require`, lancement et raccourcis dans `hyprland.lua`). Checklist de test sur le PC : `docs/tests.md`.
- Imports `qs.*` ; services en singletons dans `services/` ; composants partagés dans `composants/`.
- Une surface par écran pour le haut (`modules/barre/Haut.qml`) : barre, pastille et panneaux, avec un masque de saisie ;
  c'est ce qui permet la transformation barre → pastille → panneau.
- Commandes externes (paramètres, éclairage nocturne, terminal, dossier des fonds) réglables dans `config.json`.
- Ne pas arrêter le shell avec `qs kill` dans un script : la 0.2 peut rester bloquée en quittant et la 0.3 ne voit pas un shell lancé en 0.2 (voir `arreter_shell` dans `outils/maj.py`).
- Commandes IPC : `qs -c shell-fedora-niri ipc show`.
- Variantes abandonnées gardées dans Git : pastille à onglets (étiquette `pastille-onglets`), sous-pages en zoom-fondu (`a322309`)
  ou en carte sous la rangée comme GNOME (`ac65e01`).
