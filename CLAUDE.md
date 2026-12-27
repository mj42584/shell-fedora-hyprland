# Shell Quickshell pour Hyprland (Fedora)

Maquette de référence (22 déc. 2026) : https://claude.ai/artifact/U6mQoWbEhncx1v3b5v2utu
Ancienne maquette, encore valable pour ce que la nouvelle ne montre pas (presse-papiers, capture, OSD, dialogues) : https://claude.ai/artifact/TGtSowpXGjhxfunEod16j6
Ce fichier décrit l'interface telle qu'elle est dessinée dans la maquette et codée. En cas de doute, la maquette fait foi.

Réponds toujours en français.

## Stack
- Fedora, compositeur **Hyprland** 0.57 (config Lua), shell en **Quickshell 0.3** (0.3.2 sur le PC de mj ; la 0.2 ne suffit plus) (dépôts Fedora, Qt 6.12), en QML.
- Le dépôt s'appelle `shell-fedora-hyprland`, mais le nom technique reste **`shell-fedora-niri`** partout :
  config Quickshell `~/.config/quickshell/shell-fedora-niri/` (lancée par `qs -c shell-fedora-niri`), réglages `~/.config/shell-fedora-niri/config.json`,
  (le dossier de la config peut porter un autre nom : sur le PC de mj c'est `shell-fedora-hyprland`, lancé par `qs -c shell-fedora-hyprland` ;
  un script ne doit donc pas l'écrire en dur, voir `config_qs` dans `outils/maj.py`),
  état `~/.local/state/shell-fedora-niri/`, espaces de noms des couches, fichiers du greeter. Niri n'est plus géré.
- Hyprland par le module natif `Quickshell.Hyprland` (`services/Hypr.qml`, derrière la façade `services/Compositeur.qml`).
  Démarrage et raccourcis dans `~/.config/hypr/hyprland.lua` (`hl.on("hyprland.start", …)`), qui charge `hyprland/shell-fedora-niri.lua` ; voir `docs/hyprland.md`.
- Services : Pipewire (son, témoins micro/caméra/écran), NetworkManager (module natif `Quickshell.Networking`, service `Reseau` ; mode avion par `rfkill`), Bluetooth, UPower + power-profiles-daemon, notifications freedesktop (avec le niveau d'urgence),
  verrouillage `WlSessionLock`. Le mot de passe administrateur est demandé par `hyprpolkitagent`, pas par le shell.

## Décisions
- **Pastille seulement** (22 déc.) : la barre complète n'existe plus. Le plein écran est enregistré dans `config.json`.
- **Raccourcis Hyprland** : `Super+D` lanceur, `Super+V` presse-papiers, `Super+Z` plein écran, `Impr. écran` capture, `Super+L` verrouiller, `Super+O` vue d'ensemble, `Alt+Tab` sélecteur de tâches.
  La pastille s'ouvre à la souris.
- **Verrouillage automatique** après 5 minutes d'inactivité, écran éteint après 10, pas de veille automatique ; les trois se règlent (l'anti-veille les suspend). Le shell lance lui-même `swayidle` (`modules/verrou/Verrou.qml`).
- **Couleurs du fond d'écran** : le shell suit la palette de matugen ; les tokens ci-dessous sont les valeurs par défaut quand aucune palette n'est générée.
- Pas de widgets de bureau.

## Principe
La structure et le comportement de GNOME, avec des panneaux **opaques** (pas de verre ni de flou).
Quand un comportement n'est pas précisé ici : faire comme GNOME.

## Thèmes
Trois thèmes. Le bouton « Style sombre » des réglages rapides passe de Sombre à Mixte ; Clair se choisit dans les paramètres (comme GNOME).
- **Sombre** : shell sombre, fenêtres sombres.
- **Mixte** : shell **identique** au sombre, fenêtres claires.
- **Clair** : shell crème, fenêtres claires.

## Tokens (singleton `Theme.qml`)
| Token | Sombre et mixte | Clair |
|---|---|---|
| Panneaux (pastille, lanceur, paramètres, dialogues, OSD, dock) | `#18232B` + bordure blanche 10 % | `#F5F0E7` + bordure noire 8 % |
| Zones cliquables sans fond (survol / menu ouvert) | blanc 10 % / 16 % | noir 6 % / 8 % |
| Fenêtres | `#1B1C21` / `#15161A` (mixte : clair) | `#FFFFFF` / `#FAFAFB` |
| Texte | blanc 92 % ; secondaire 72 % ; discret 60 % | noir 87 % ; secondaire 60 % |
| Inactif (tuiles, pistes) | blanc 8 % | noir 6 % |
| Accent (un seul) | `#BB4F4F` corail ; ou celui d'une palette (`Theme.palettes`) | idem |
| Urgent | **= accent** (pas de rouge à part) | idem |
| Témoins de confidentialité | `#FFA348` sur fond orange 18 % | `#C64600` sur fond orange 14 % |
| Erreur mot de passe | `#FF7B72` | `#C01C28` |
| Ombre panneau | `0 20 50 noir 45 %` | `0 20 50 noir 18 %` |

- Police : **Adwaita Sans** (400 et 600), **Adwaita Mono** pour le terminal. Tailles : 120 (heure de l'écran de connexion), 28 (titre/heure), 18 (titre de dialogue), 15 (libellé), 13 (courant), 12 (secondaire).
- Arrondis : 12 (fenêtres), 16 (blocs, sous-menus), 20 (panneaux, pastille ouverte, bulles, dialogues, dock),
  pilule (boutons des réglages rapides, pastille, champs, curseurs, interrupteurs, points).
  **Concentriques, à la Apple** : un élément posé dans un autre a pour rayon celui du contenant moins la marge qui les sépare
  (`Theme.interieur(exterieur, marge)`, 4 au minimum) : lignes des sous-pages, du lanceur et des menus, cartes et blocs dans les panneaux,
  boutons des dialogues. Aucun rayon écrit en dur : tout passe par `Theme.arrondi` ou une demi-hauteur.
- Espacements : grille de 4 px (4, 8, 12, 16, 24). Pastille 32 ; 8 px au-dessus d'elle, 8 px entre elle et les fenêtres.
  L'écart compte les gaps de Hyprland (`gaps_out` + `border_size`, lus dans `hyprland.lua`).
- Fond d'écran : la lune (`design/fond-lune.jpg`), couleur de repli `#3F6C7F`.

## Éléments
1. **Pastille** (`modules/barre/Haut.qml`), une par écran, centrée en haut. Elle ne montre que l'heure, le témoin de confidentialité,
   la tasse de l'anti-veille et le point de notification (ou la cloche barrée) ; sa largeur s'adapte (64 px, +21 pour le témoin, +22 pour la tasse, +24 pour le point, +22 pour la cloche).
   **Survol** (400 ms, réglable) et **clic gauche** l'ouvrent ; chacun se désactive, mais pas les deux à la fois. Clic gauche désactivé : il ne la referme pas non plus. Un clic dans un vide du panneau ne ferme jamais. Ouverte au survol, elle se referme 300 ms après la sortie de la souris
   et ne prend le clavier qu'au premier clic ; un clic la garde ouverte. Un clic à côté ou Échap referme.
   Clic droit, ou clic du milieu (tap à trois doigts) : plein écran, et retour ; rien ne se rouvre au survol tant que la souris n'est pas sortie.
2. **Pastille ouverte** (`modules/barre/PanneauPastille.qml`).
   Clic gauche : la pastille **s'étire en panneau** (même boîte, 400 px, ressort), à **pages verticales** comme le centre de contrôle de l'iPhone
   (planche « Pastille ouverte : en-tête fixe, pages verticales aimantées ») :
   - **En-tête fixe**, hors du défilement : batterie (vers Mode d'alimentation) | date + heure et les icônes de la pastille | ⚙ (paramètres du shell, 18) et ⏻ qui ouvre un menu
     (Verrouiller, Mettre en veille, Redémarrer…, Éteindre…, Se déconnecter…). Ouverte, la pastille grandit de 4 px vers le haut (à 4 px du bord) :
     l'heure ne glisse qu'à l'horizontale ; batterie et ⏻ (32 px) sont à 4 px du haut et du bord, concentriques avec le coin.
     À l'ouverture les icônes glissent depuis la pastille au rythme du ressort, puis, l'heure en place (450 ms), la date arrive en glissant de 8 px
     vers la gauche avec un fondu (250 ms) ; elle repart de même à la fermeture. Un clic sur l'heure referme.
   - Dessous, une page à la fois (`Etat.panneau`) : 1 **Notifications** (non lues, 250 px au plus, fondu en haut et en bas ; puis le calendrier),
     2 **Réglages** (les réglages rapides, voir 4), 3 **Lecture** (le lecteur en grand, seulement s'il y a un lecteur MPRIS).
   - Points verticaux dans la marge droite, l'actif s'étire en pilule 6×18 ; un clic y va.
   - **Aimantation** : la molette ou les deux doigts font suivre le contenu, puis il se cale sur une page avec un léger rebond (600 ms, ~1,5 %) ;
     petit geste (50 à 360 px) = 1 page, grand geste = 2 ; résistance aux extrémités. Une liste qui peut encore défiler défile d'abord ; ↑ ↓, Pg préc. / Pg suiv.
   - Dans une **sous-page des Réglages**, pas de changement de page (molette, glissement, flèches) et les points s'effacent.
   - **Page à l'ouverture** (`Etat.pageAuto`, réglable ; automatique par défaut) : urgence → Notifications ; nouvelles depuis la dernière ouverture → Notifications ; un morceau en lecture → Lecture ;
     rouverte dans les 30 s → la dernière page vue ; sinon Réglages. Les non lues déjà vues ne comptent pas.
   - La hauteur suit la page au ressort, sans espace vide.
   Un clic à côté ou Échap la referme (Échap ferme d'abord le menu ⏻ ou la sous-page).
3. **Plein écran** (`Super+Z`, clic droit ou du milieu sur la pastille, ou les paramètres ; enregistré) : la pastille est cachée,
   les fenêtres prennent la place ; la souris au bord haut la fait revenir (sauf « Clavier seulement »), elle repousse les fenêtres, puis repart 400 ms après la sortie.
   Bulles et OSD restent visibles. Ouverte puis quittée, elle se referme d'abord en pastille, puis remonte. Elle part et revient au rythme des fenêtres (250 ms sans rebond), pas avec son ressort.
   Au démarrage de la session, elle descend depuis le haut de la même façon, et les fenêtres avec elle.
4. **Réglages rapides de GNOME, à l'identique** (gnome-shell `panel.js`, `quickSettings.js`, `_quick-settings.scss`) :
   - Page Réglages de la pastille : 400 px, marge 18. Ordre : curseurs, grille de boutons.
   - Curseurs fins (piste 4 px remplie en accent, poignée ronde 20 px) : volume (bouton muet à gauche, flèche → sous-page Sortie son à droite),
     micro (seulement quand une appli l'utilise), luminosité.
   - Grille 2 colonnes, écart 12, boutons pilule 48 px (icône 16, titre en gras, sous-titre) ; coché = fond accent, partie flèche un peu plus claire, séparateur 1 px.
     Dans l'ordre (8 tuiles) : Wi-Fi, Bluetooth, **Énergie** (sous-titre Performance / Équilibré / Économie, coché hors Équilibré),
     Éclairage nocturne, Style sombre (coché = Sombre, décoché = Mixte), Ne pas déranger, Mode avion,
     **Anti-veille** (comme Caffeine : ni verrouillage, ni écran éteint, ni veille automatiques ; sous-titre = temps restant ; sa flèche ouvre les durées :
     jusqu'à désactivation, 30 min, 1 h, 2 h ; choisir une durée la coche et reste sur la sous-page ; non enregistré).
   - **Wi-Fi et Ethernet** (service `Reseau`) : la liste cherche les réseaux tant qu'elle est ouverte ; le réseau actif d'abord, puis les connus, puis par signal.
     Sous le nom : Connexion…, Connecté ou la raison de l'échec. Chevron à droite du réseau actif : Se déconnecter ; pendant une connexion, Annuler revient au réseau d'avant.
     Mot de passe demandé avant de se connecter (la connexion en cours n'est pas coupée) ; refusé, le dialogue reste avec le texte sélectionné.
     La liste reste courte : le reste est dans la page « Réseau » des paramètres (« Paramètres réseau » en pied).
     « Connecté · sans Internet » ou « page à ouvrir » (hôtel, gare : notification et bouton « Ouvrir la page »), aussi en sous-titre de la tuile ;
     il faut le paquet `NetworkManager-config-connectivity-fedora`, sinon NetworkManager ne vérifie rien.
     Un réseau nouveau qui échoue ou qu'on annule n'est pas gardé. Wi-Fi d'entreprise : ouvre `commandeParametresWifi`.
     Câble branché : ligne « Ethernet » en tête (vitesse du lien) ; câble utilisé : la tuile s'appelle Ethernet et son clic ouvre la liste.
     Essai sans toucher à la vraie connexion : `outils/faux-nm.py`.
   - **Sous-pages (écart assumé avec GNOME, façon Windows 11)** : la flèche de Wi-Fi, Bluetooth, Énergie, Anti-veille, Sortie son
     ouvre une sous-page qui remplace tout le contenu du panneau, au rythme de GNOME : la vue affichée s'efface (150 ms),
     le panneau prend la nouvelle hauteur (200 ms), puis l'autre vue apparaît en fondu (150 ms) ; aucun glissement ni zoom ; pareil au retour.
     Hauteur : au plus celle de la vue principale, réduite au contenu quand il est plus court ; au-delà, la liste défile.
     En-tête : retour ‹ + titre 20 px + interrupteur (si la tuile en a un) ; liste défilante (lignes 40 px, l'élément actif en tête, coché,
     barre de défilement) ; en pied, séparateur + « Paramètres … ». Retour par ‹ ou Échap.
   - La limite de charge à 80 % n'est pas ici (elle est dans les paramètres d'alimentation, comme GNOME).
5. **Dialogues** (comme GNOME) : écran assombri à 50 %, dialogue centré 400 px.
   Extinction : « Éteindre » / « Le système va s'éteindre automatiquement dans 60 secondes. » avec Annuler et Éteindre (accent) ; même dialogue pour Redémarrer et Se déconnecter.
   Mot de passe d'un réseau Wi-Fi protégé : même composition, champ en pilule avec l'œil pour afficher le mot de passe (masqué de nouveau à chaque ouverture).
6. **Lanceur** (`modules/lanceur/`) : panneau centré 720×660, écran assombri à 35 %, champ 64 px, ⚙ vers ses paramètres.
   Champ vide : la **grille des applis** (6 colonnes, icônes 48 ; 40 ou 60 au choix) : « Dans le dock », « Souvent utilisées » (une rangée, sans répéter le dock), « Toutes les applications ».
   Catégories en pastilles au-dessus (Tab / Maj+Tab), d'après les `Categories` des `.desktop`, les vides sont cachées. Flèches dans la grille, appli choisie = anneau accent.
   Les lancements (lanceur et dock) sont comptés dans `dock.json`. Grille éteinte dans les paramètres : le champ seul.
   Avec une requête (sans accents ni majuscules) : résultats groupés (Applications, Fichiers), ligne active = accent. Échap efface, puis ferme ; aide clavier en pied.
   **Fond d'écran** : taper « fond d'écran » ou « wallpaper » ajoute une rubrique **Wallpaper** sous Fichiers, avec le contenu de `~/Pictures/Wallpapers`
   (miniature à la place de l'icône, « Fond d'écran actuel » en sous-titre). ↵ ouvre l'image ; **Ctrl+W** en fait le fond d'écran, le lanceur reste ouvert
   (aide en pied seulement sur une ligne Wallpaper), puis `matugen image` recolore. Le fond est dessiné par le shell (`modules/fond/Fond.qml`, fondu au changement).
   Dossier et commande dans `config.json`.
   **Sources de recherche** (`services/Sources.qml`, un fichier par source dans `modules/lanceur/sources/`, un interrupteur chacune dans les paramètres du lanceur) :
   calcul et conversions (`qalc`, cours des devises une fois par jour), commandes (`> htop`) ; puis Applications ; puis actions du shell, paramètres,
   fenêtres ouvertes, favoris de Firefox et de Chrome (`outils/favoris.py`) ; puis Fichiers ; puis Wallpaper et la recherche web (Google par défaut, **Ctrl+↵** depuis n'importe quelle ligne ;
   rien n'est envoyé avant ; une recherche ou un favori ouvert donne le focus au navigateur, `Compositeur.ouvrirWeb`). Émojis et presse-papiers : seulement dans `Super+V`. Pour en ajouter une : voir `Source.qml`. Pas d'addons externes.
7. **Notifications** :
   - Normale : bulle 360 px en haut à droite, ou sous la pastille (réglable ; à droite quand même tant que la pastille est ouverte), à 56 px du haut (16 en plein écran), pendant 5 s (réglable), puis elle part vers la droite (les autres glissent à leur place)
     et un point accent apparaît dans la pastille. Les non lues sont gardées et listées dans sa page Notifications.
   - Quatre bulles normales au plus, les plus anciennes vont dans la pastille. Une notification passagère (`transient`) n'est pas gardée après sa bulle.
   - **Croix toujours visible** (28 px) sur chaque bulle et chaque carte : elle efface la notification. « Tout effacer » vide la liste (sauf les urgentes).
   - **Batterie faible** (20 %) : notification normale, retirée au branchement du chargeur.
   - **Urgente** (ex. batterie 5 %) : bulle sur fond accent en haut à droite, qui **reste tant que le problème n'est pas réglé**
     (jusqu'au branchement du chargeur). Sa croix la range dans la pastille, le point reste allumé ; action « Activer l'économie d'énergie ».
8. **Témoins de confidentialité** (comme GNOME) : icône orange (micro, caméra ou partage d'écran) entre l'heure et le point de notification.
9. **OSD** volume / luminosité : pilule 320×56 en bas au centre, icône + jauge.
10. **Verrouillage épuré** (`WlSessionLock` ; planche « Verrouillage épuré » ; `modules/verrou/EcranVerrou.qml`) : **le fond d'écran seul**,
    ni heure ni notifications (sur un PC, le verrouillage vient de l'inactivité, on ne s'en sert pas pour lire).
    Souris (un vrai mouvement, pas ceux envoyés à l'apparition) ou touche : la pastille descend à sa place (8 px du haut) au ressort, avec un cadenas (Papirus `changes-prevent`) ;
    la première touche compte déjà. En saisie, un point par caractère (8 px, écart 6, 16 au plus) remplace le cadenas : la pastille s'élargit **d'abord**
    (180 ms, sans rebond, vitesse gardée en frappe rapide), **puis** le point apparaît en fondu (150 ms) ; effacé, il part tout de suite.
    À droite, un **œil** (`view-reveal` / `view-conceal`) affiche le mot de passe en clair (Adwaita Mono, la largeur suit le texte) ou le masque.
    **Verr. Maj** : marqueur orange (rond 24 px, `composants/VerrMaj.qml`) dès le réveil, à droite du cadenas, puis avant l'œil pendant la saisie (état du clavier principal par `hyprctl devices -j`, relu au relâchement de la touche) ; sa place s'ouvre avec la largeur, puis il arrive en fondu.
    Erreur : vibration 400 ms, points à l'accent d'un coup, puis effacés (800 ms) et le cadenas revient. Succès : le cadenas s'ouvre (350 ms), puis on déverrouille.
    10 s sans rien, ou Échap : la pastille remonte et le champ se vide. Shell planté écran verrouillé : relancé, il reprend le verrou (`hyprctl locked`). Seul texte possible : PAM inutilisable, sous la pastille. Pas de bouton Éteindre.
    **Entrée et sortie** : bouton Verrouiller ou inactivité (`Etat.verrouiller()`) → la pastille ouverte se referme d'abord, puis elle remonte
    et le fond d'écran recouvre les fenêtres en fondu (250 ms, dans la surface du haut, sous la pastille, décodé dès le démarrage ; la place réservée ne bouge pas),
    puis on verrouille sur le même fond (décodé avant la première image : pas d'aplat). Au déverrouillage, ce voile s'efface ; la pastille est déjà en place. L'IPC `verrou verrouiller` (signal lock, avant la veille) verrouille tout de suite, sans animation.
11. **Presse-papiers, émojis et caractères** (`Super+V`, comme Win+V de Windows 11 et l'extension Glyphous ; planche « Presse-papiers ») :
    panneau centré 400×520, onglets segmentés « Presse-papiers », « Émojis », « Caractères » (Ctrl+Tab), champ de recherche en pilule.
    - Presse-papiers : historique de **cliphist** (le plus récent en haut, images en miniature), cartes dont l'active est en accent ;
      épingler (Ctrl+P, gardé dans `~/.local/state/shell-fedora-niri/`, survit à « Tout effacer »), supprimer (Suppr), « Tout effacer » en pied.
    - Émojis : grille 8 colonnes, catégories en haut (Récents puis les 9 groupes Unicode, Tab pour passer à la suivante), bouton de ton de peau ;
      noms et mots-clés **en français** (CLDR), nom de l'émoji actif en pied. Caractères : même grille (ponctuation, devises, latin, grec,
      flèches, maths, nombres, formes, technique), recherche par nom anglais ou `U+…`.
    - ↵ ou clic : le panneau se ferme et le contenu est collé dans la fenêtre active (`outils/coller.sh` : Ctrl+V, ou Ctrl+Maj+V dans un terminal ; un émoji tapé, Chrome le perd) ; Ctrl+C copie seulement.
      Données : `outils/glyphes.py` (paquets `unicode-emoji`, `cldr-emoji-annotation`), police `google-noto-color-emoji-fonts`.
12. **Capture d'écran** (comme GNOME, disposition de Windows 11) : `Impr. écran`.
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
    Page Lecture de la pastille (`modules/notifs/PageLecture.qml`, voir 2) :
    pochette (ou une note), appli · état, titre en gras, artiste · album, ⏮ (au-delà de 3 s : début du morceau), ⏯ rond accent 40, ⏭ ;
    piste 4 px à l'accent avec les temps (cliquable si le lecteur le permet, cachée sans durée). Lecteur suivi : celui qui joue, sinon le dernier qui a joué.
    Touches média → `qs -c shell-fedora-niri ipc call media basculer|pause|suivant|precedent`.
    Pas encore tranché : note ♪ près de l'heure, OSD du morceau.
14. **Dock** (comme le dock de GNOME ; planches « Dock » et « Lanceur : épingler au dock » ; service `Dock`, module `modules/dock/DockEcran.qml`) :
    un par écran, en bas au centre à 8 px du bord, cases 48 avec icônes 36 (24 à 56 au choix). Il peut être retiré, ou n'être que sur le premier écran.
    **Masquage automatique** (ou « Toujours visible » : `PlaceDock.qml` lui réserve sa place) : les fenêtres vont jusqu'en bas ; la souris au bord bas fait monter le dock (250 ms sans rebond), il repart 400 ms après la sortie,
    et reste tant qu'un menu est ouvert ou que l'espace de travail affiché n'a aucune fenêtre (pas en plein écran).
    Ordre : épinglées | applis ouvertes non épinglées | « Afficher les applications » (ouvre le lanceur).
    Points sous l'icône = fenêtres ouvertes (3 au plus) ; appli active = pilule accent 14×4 ; pulsation entre le lancement et la fenêtre ; infobulle avec le nom après 500 ms de survol (`Theme.delaiInfobulle`).
    Clic : lance, ou va à la fenêtre ; sur l'appli active, passe à sa fenêtre suivante (pas de réduction sous Hyprland). Clic du milieu : nouvelle fenêtre.
    Clic droit : fenêtres (point accent sur l'active), actions du `.desktop`, Épingler / Retirer du dock, Infos de l'application (Logiciels), Quitter.
    Fenêtres par `ToplevelManager` (wlr-foreign-toplevel). Épingles dans `~/.local/state/shell-fedora-niri/dock.json`.
    Lanceur : **Ctrl+D** épingle ou retire l'appli de la ligne active (aide en pied), « Dans le dock » en sous-titre.
    Idées pour plus tard : `docs/dock.md`.
15. **Écran de connexion** (greeter Quickshell pour greetd, à la place de tuigreet) : la pastille ouverte en carte, 400×282, en haut au centre.
    En-tête : session (liste des `wayland-sessions`, Hyprland par défaut), date et heure, ⏻ ; avatar 80, nom (‹ › quand il y a plusieurs comptes),
    champ en pilule avec Verr. Maj, œil et bouton accent ; message dessous. Erreur : bord rouge, le champ tremble. Les autres écrans n'ont que la pastille.
    Accepté : la carte redevient pastille (ressort), puis tout s'efface.
    Fondu vers le noir au lancement ; la session en sort en fondu (le fond d'écran du shell part du noir, la pastille descend), sans texte entre les deux
    (la sortie de la session va au journal par `systemd-cat -t session`).
    Code dans `greeter/` (config Quickshell à part, `Theme.qml` réduit, toujours sombre ; composants partagés par liens), lancé par greetd
    dans un Hyprland minimal (`greeter/hyprland.lua`, sans `start-hyprland` pour que le secours marche). greetd ne lit pas `~/.config` : le shell recopie accent,
    fond des panneaux, fond d'écran, curseur (s'il est choisi dans les paramètres), `~/.face` et la session préférée dans `/etc/greetd/shell-fedora-niri/theme` (`outils/greeter-sync.sh`, depuis `Theme.qml`).
    Dernier compte et dernière session : `/var/lib/greetd/shell-fedora-niri.json`. Installation : `greeter/installer.sh` (`--retour` remet tuigreet) ;
    essai sans rien installer : `outils/essai-greeter.sh` (fenêtre + faux greetd, mot de passe `test`).
    Secours : si Quickshell plante ou sur Ctrl+Alt+Retour arrière, `lancer.sh` repasse sur tuigreet ; si le script ne démarre pas, la commande de greetd passe à tuigreet.
    SELinux : greetd (`xdm_t`) lit `/etc/greetd` mais ne peut pas y exécuter : les scripts vont dans `/usr/local/bin/shell-fedora-niri-greeter*` (`bin_t`).
16. **Vue d'ensemble** : celle de Hyprland (plugin hyprland-scroll-overview, `Super+O` ; compilé et chargé par `outils/vue-ensemble.sh`, à une version fixée dans le script), ouverte aussi par le coin actif en haut à gauche (`modules/coin/Coin.qml`).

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
18. **Paramètres du shell** (planche « Paramètres du shell » de la nouvelle maquette ; `modules/parametres/FenetreParametres.qml`) : une fenêtre comme les autres,
    rangée par Hyprland (pas flottante) ; sous 820 px de large, les rubriques se réduisent à leurs icônes
    (⚙ de la pastille ouverte, « Paramètres du shell » dans le lanceur, `ipc call parametres ouvrir`), rubriques à gauche (`Etat.parametres` = la rubrique affichée).
    Une page par rubrique (`PageXxx.qml`), faite de `Groupe` et de lignes (`LigneBascule`, `LigneSegments`, `LigneReglette`, `LigneListe`) qui prennent
    le nom du réglage dans `Config` (`cle`). Son icône d'appli : celle des Paramètres de GNOME (`org.gnome.Settings`), dans le thème choisi. `ipc call parametres page <rubrique>` : fond, couleurs, icones, pastille, dock, lanceur, notifs, reseau, verrou, connexion, langue, defauts, raccourcis, maj.
    - **Fond d'écran** (`PageFond.qml`) : aperçu, « Choisir une image… » (zenity), grille des images du dossier (un clic l'applique, sans quitter la page),
      « Dossier des images ». Aucun réglage de couleur ici.
    - **Couleurs** (`PageCouleurs.qml`) : les trois thèmes, puis accent et panneaux au choix : « Fond d'écran » (`couleursAuto`, matugen),
      « Palettes » (8 prêtes, `Theme.palettes` ; `palette` dans `config.json`) ou « Personnalisées » (`accent` et `panneau`, choisis par zenity ;
      `Theme.perso` garde la teinte des panneaux lisible). Hors « Fond d'écran », matugen n'est plus appelé.
    - **Icônes et curseur** (`PageIcones.qml`) : les thèmes installés, chacun avec son aperçu (`outils/apparence.py` : fichiers d'icônes, Xcursor converti en PNG).
      Icônes des applis (`icones`, service `Icones`, sans relancer le shell ; aussi `gsettings`) ; curseur et taille 24 / 32 / 48 (`curseur`, `curseurTaille`,
      par `hyprctl setcursor`, `XCURSOR_*` et `gsettings`, dans `services/Hypr.qml`). Rien choisi = Papirus-Dark, et le curseur de Hyprland n'est pas touché.
    - **Réseau** (`PageReseau.qml`) : tout ce que fait la liste du panneau (interrupteur, Ethernet, réseaux à portée avec Se connecter / Annuler / Se déconnecter), puis réseaux enregistrés (même hors de portée) avec « Connexion auto » (`autoconnect` du profil) et Oublier,
      « Réseau masqué » (le dialogue du mot de passe, avec le nom à taper ; `outils/wifi-masque.sh`), « Réglages avancés » (`commandeParametresWifi`), et `nmtui` dans le terminal.
      « Détails » (Wi-Fi et Ethernet, `DetailsReseau.qml`) : IP, passerelle, DNS, MAC, chacun à copier. « Partager » (réseau enregistré) : QR code et mot de passe en clair
      (`modules/dialogues/PartageWifi.qml`, `outils/wifi-partage.sh`, paquet `qrencode`) ; copié, le mot de passe ne va pas dans l'historique de cliphist.
      Les nouveaux réglages réseau vont ici, pas dans le panneau.
    - **Logiciels par défaut** (`PageDefauts.qml`, `outils/defauts.py`) : navigateur, courriel, agenda, fichiers, photos, musique, vidéos, PDF, texte ; les mêmes réglages que GNOME
      (`gio mime`, `mimeapps.list`), une appli prend tous les types de sa sorte qu'elle sait ouvrir. Terminal : `terminal` de `config.json`.
      Un raccourci de `hyprland.lua` suit ces choix en lançant `~/.local/bin/shell-defaut lancer terminal` (ou `web`, `fichiers`…), sans passer par qs : il marche shell planté.
    - **Langue** (`PageLangue.qml`) : celle du système par défaut, ou une des traductions (`langue` dans `config.json`) ; changée tout de suite, sans relancer.
      Les dates, le calendrier, les noms des émojis et l'écran de connexion suivent. Seule l'interface du shell change : les applis gardent la langue du système.
      **Clavier** : disposition et variante (`outils/claviers.py`, noms traduits par xkeyboard-config) ; `clavier` dans `config.json`, « fr » ou « fr:oss »,
      par `hyprctl eval` dans `services/Hypr.qml`, sans toucher à `hyprland.lua`. Vide = celui de `hyprland.lua`. L'écran de connexion garde celui du système (`localectl`).
    - **Raccourcis** (`PageRaccourcis.qml`) : les touches sont lues dans `hyprland.lua` et les fichiers qu'il charge (`outils/raccourcis.py`, `hyprctl binds` ne disant pas
      ce que lance un raccourci Lua) ; « Actualiser » fait `hyprctl reload` puis relit. Une action sans raccourci lisible affiche « Introuvable ».
19. **Sélecteur de tâches** (`Alt+Tab`, comme GNOME ; `modules/alttab/Selecteur.qml`) : panneau centré sur l'écran actif, une case de 112 px par appli (icône 64, anneau accent
    comme dans la grille du lanceur), la dernière utilisée d'abord, tous espaces confondus. Alt+Maj+Tab à l'envers. Une appli à plusieurs fenêtres montre leurs titres dessous :
    Alt + la touche au-dessus de Tab (²) passe de l'une à l'autre, aussi à froid pour l'appli active. ← → et ↑ ↓, souris. Alt relâché ou ↵ : on y va ; Échap ou clic à côté : rien ne change.
    Montré après 150 ms (`Theme.delaiAltTab`) : un Alt+Tab court ne montre rien. Il disparaît d'un coup : la surface doit rendre le clavier avant `Compositeur.activer()`.
    L'ordre d'avant le lancement du shell vient de `focusHistoryID` (`hyprctl clients`).
    Touches par raccourcis globaux de Hyprland (`hl.dsp.global`, `GlobalShortcut`), pas par `qs ipc` : l'ordre est sûr et rien n'est lancé à chaque Alt.
    Le relâchement est posé sur `code:64` et non `ALT_L`, qui ne se déclenche pas si Tab est encore enfoncé.
20. **Mochi** (facultatif, installé à part ; `docs/mochi.md`) : compagnon animé tiers, par XWayland. Règles et lancement dans `hyprland/shell-fedora-niri.lua` ;
    `Compositeur.compagnon()` le tient hors du dock, d'Alt+Tab, de la recherche de fenêtres et du compte des fenêtres d'un espace.
    `outils/mochi.py` remplace son extension GNOME (mêmes signaux D-Bus : frappe, appli active, absence).

## Mouvement
Durées dans `Theme.qml`, animations dans `composants/`. **Aucune durée ni courbe écrite en dur dans un module**, sauf les exceptions ci-dessous.
| Cas | Composant | Durée |
|---|---|---|
| Apparaître / disparaître | `Fondu on opacity {}` (`retard` pour attendre) | 250 ms / 150 ms |
| Glisser vers une place, un onglet, un choix | `Anim` | 250 ms, sans rebond |
| Survol, coché, jauge | `AnimCouleur` (`Theme.dureeEtat`) | 150 ms |
| La pastille change de forme (largeur, ouverture, point) | `Ressort` | 700 ms, ≈ 2 % de dépassement (raideur 170, amortissement 20) |
| Partir ou revenir par un bord (pastille, dock) | `Ressort { rebond: false }` | 250 ms |
| Page aimantée, changement de fond | `Theme.dureeLente` | 600 ms |
| En cours (lancement, enregistrement) | `Pulsation on opacity {}` | 600 ms par sens |
| Mot de passe refusé | `Vibration` | 400 ms |
- Fondu avec 8 px de déplacement au plus, ou échelle depuis 0,96. Les panneaux partent de l'élément cliqué.
- **Une forme à la fois** : la pastille ouverte se referme d'abord (`Theme.ressortPose`, 400 ms), puis remonte (plein écran, verrouillage). Elle remonte sans rétrécir.
- **Sens d'une animation** : dans un `Behavior`, le lire dans `targetValue` (ce que fait `Fondu`), jamais dans une autre propriété, qui peut encore avoir son ancienne valeur.
- La ligne active d'une liste (lanceur, émojis, presse-papiers) change sans animation : elle suit le clavier.
- Exceptions : la frappe au verrouillage (180 / 150 / 100 ms), les sous-pages au rythme de GNOME (150 / 200 / 150), le sélecteur de tâches (fermé sans fondu), la date de l'en-tête (après 450 ms), le départ de l'écran de connexion.

## Clavier et écrans
- Contour clavier : anneau 2 px couleur accent, décalé de 2 px, uniquement en navigation clavier (jamais au clic).
- Plusieurs écrans : une pastille par écran, qui s'ouvre sur l'écran où l'on a cliqué ;
  bulles et OSD sur l'écran actif (focus du compositeur).

## Icônes
- Shell : **toutes en Papirus symboliques** (Papirus-Dark en sombre et mixte, Papirus en clair), recolorées dans la couleur du texte
  (composant `Icone`, noms courts du shell traduits en noms Papirus).
- Applications (lanceur 32 px, notifications 40 px, fichiers 24 px) : le thème choisi dans les paramètres (Papirus-Dark par défaut, et pour ce qu'il n'a pas), par `Icones.chemin(nom, secours)`.
- Dossiers : couleur de l'accent avec `papirus-folders`, appliquée par `outils/dossiers-accent.py` à chaque changement d'accent
  (teinte Papirus la plus proche ; copie perso de Papirus dans `~/.local/share/icons`, sans sudo).
- **Kitty** : fond des panneaux sombres du shell, opaque, dans les trois thèmes ; curseur et sélection à l'accent, onglets en pilules,
  16 couleurs adoucies fixes. `outils/kitty.py`, lancé par `Theme.qml`, écrit `~/.config/kitty/shell-fedora-niri.conf`, inclus en dernier par `kitty.conf` ; police, marges et opacité restent dans `kitty.conf`.
  Il écrit aussi l'invite **starship** (`~/.config/kitty/starship.toml`, désigné par `STARSHIP_CONFIG` dans `~/.bashrc.d/starship.sh`) : une seule ligne, dossier, git, ❯ (rouge après une erreur) ; ni pilule ni ligne vide.
- La bordure de la fenêtre active prend l'accent (`hyprctl eval`, dans `services/Hypr.qml`).

## Langues
- Les textes sont écrits **en français dans le code** et passent tous par `Langue.tr("…")` (`Langue.qml`), avec `%1`, `%2` pour les valeurs : jamais de morceaux de phrase collés avec `+`.
  Dates : `Langue.date(d, Langue.tr("d MMMM"))`. `outils/maj.py` a son `tr()` (langue reçue par `SHELL_LANGUE`) ; `capture.sh` et `enregistrer.sh` reçoivent leurs textes en variables `T_…`.
- Une langue = un fichier `traductions/<code>.json` (texte français → traduit) ; marche à suivre dans `traductions/LISEZMOI.md`. Un texte vide s'affiche en anglais.
- **Après avoir ajouté ou changé un texte** : `python3 outils/traduire.py en`, puis remplir l'anglais dans `traductions/en.json` (`traduire.py --test`, lancé par GitHub, le réclame).
- Pas traduits : les commandes dans un terminal, `install.sh`, les commentaires.

## Code
- Installation : `install.sh` (Hyprland s'il manque, par le COPR `lionheartp/Hyprland`, paquets, matugen, Papirus, config Hyprland `hyprland/hyprland.lua` s'il n'y en a aucune, `require`, lancement et raccourcis dans `hyprland.lua`, vue d'ensemble, écran de connexion s'il n'y en a pas d'autre). Checklist de test sur le PC : `docs/tests.md`. Tests des outils (`--test`) : `.github/workflows/tests.yml`.
- Imports `qs.*` ; services en singletons dans `services/` ; composants partagés dans `composants/`.
- Une surface par écran pour le haut (`modules/barre/Haut.qml`) : la pastille et ce qu'elle ouvre, avec un masque de saisie.
- `outils/gardien.sh` lance le shell depuis `hyprland.lua`, le relance s'il s'arrête sans qu'on l'ait demandé, et après trois arrêts courts verrouille à sa place
  (`swayidle` + `swaylock`, mêmes délais). Sortie normale ou SIGTERM = arrêt voulu. Un script qui arrête le shell doit arrêter le gardien d'abord (`arreter_gardien` dans `outils/maj.py`).
- Commandes externes (paramètres, éclairage nocturne, terminal, dossier des fonds) réglables dans `config.json`.
  Tout programme appelé par défaut doit être installé par `install.sh` : `kitty`, `nm-connection-editor`, `blueman-manager`, `pavucontrol` (les Paramètres de GNOME ne sont pas là sur une Fedora neuve).
- Ne pas arrêter le shell avec `qs kill` dans un script : la 0.2 peut rester bloquée en quittant et la 0.3 ne voit pas un shell lancé en 0.2 (voir `arreter_shell` dans `outils/maj.py`).
- Un `component` en ligne ajouté à un fichier existant casse le rechargement à chaud de Quickshell (« is not a type », toute l’interface disparaît) alors qu’un démarrage à neuf marche : préférer un fichier à part, et essayer aussi le rechargement (`git pull` avec le shell ouvert).
- Commandes IPC : `qs -c shell-fedora-niri ipc show`.
- Variantes abandonnées gardées dans Git : barre complète (avant le 22 déc., `f4e0b00`), pastille à onglets (étiquette `pastille-onglets`), sous-pages en zoom-fondu (`a322309`)
  ou en carte sous la rangée comme GNOME (`ac65e01`).
