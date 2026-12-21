# Shell Quickshell pour Hyprland (Fedora)

Maquette de référence (à jour, 14 déc. 2026) : https://claude.ai/artifact/TGtSowpXGjhxfunEod16j6
Ce fichier décrit l'interface telle qu'elle est dessinée dans la maquette. En cas de doute, la maquette fait foi.

Réponds toujours en français.

## Stack
- Fedora, compositeur **Hyprland** 0.57 (config Lua), shell en **Quickshell** (QML), lancé avec `qs`.
  **20 déc. : Niri n'est plus géré** (code, config et doc retirés ; le dépôt garde son nom `shell-fedora-niri`).
- Module natif `Quickshell.Hyprland` (`services/Hypr.qml`, derrière la façade `services/Compositeur.qml`) ; voir `docs/hyprland.md`
- Config : `~/.config/quickshell/` ; démarrage et raccourcis dans `~/.config/hypr/hyprland.lua` (`hl.on("hyprland.start", …)`)
- Services : Pipewire (son, témoins micro/caméra/écran), NetworkManager, Bluetooth, UPower + power-profiles-daemon,
  notifications freedesktop (avec le niveau d'urgence), verrouillage `WlSessionLock`, agent polkit `hyprpolkitagent` (20 déc. : plus de dialogue polkit dans le shell)

## Décisions (14 déc. 2026)
- **On repart de zéro** : aucune reprise de l'ancien dépôt monshell.
- **Remplacement direct** de l'ancien shell (waybar, fuzzel…), sans période de transition.
- **Barre ou pastille** : le choix est enregistré dans un fichier de config du shell ; un clic droit sur l'heure (barre ou pastille) passe de l'une à l'autre (15 déc. : la tuile « Barre » est retirée).
- **Raccourcis Hyprland** : `Super+D` ouvre le lanceur, `Super+Z` bascule le mode plein écran, `Super+V` le presse-papiers, `Impr. écran` l'outil de capture (16 déc.). Le centre de contrôle s'ouvre à la souris. Pas de raccourci pour la bascule barre / pastille ni pour le verrouillage pour l'instant.
- **Verrouillage automatique** après 5 minutes d'inactivité.
- **Couleurs du fond d'écran** : le shell suit les couleurs produites par l'outil qui recolore depuis le fond d'écran (matugen dans la config actuelle).
  Les tokens ci-dessous sont les valeurs par défaut quand aucune palette n'est générée.

## Principe
La structure et le comportement de GNOME, avec des panneaux **opaques** (pas de verre ni de flou).
Quand un comportement n'est pas précisé ici : faire comme GNOME.

## Thèmes
Trois thèmes. Le bouton « Style sombre » du centre de contrôle passe de Sombre à Mixte ; Clair se choisit dans les paramètres (comme GNOME).
- **Sombre** : shell sombre, fenêtres sombres.
- **Mixte** : shell **identique** au sombre (aucune différence de noir, comme GNOME), fenêtres claires.
- **Clair** : shell crème, fenêtres claires.

## Tokens (singleton `Theme.qml`)
| Token | Sombre et mixte | Clair |
|---|---|---|
| Barre | = panneaux (`#18232B` ; 15 déc., au lieu de `#0B1216`) | `#F5F0E7` + bordure noire 8 % |
| Zones de la barre (survol / panneau ouvert) | blanc 10 % / 16 % | noir 6 % / 8 % |
| Panneaux (centre de contrôle, calendrier, lanceur, dialogues, OSD) | `#18232B` + bordure blanche 10 % | `#F5F0E7` + bordure noire 8 % |
| Pastille | = panneaux, avec leur bordure (15 déc. : plus de noir, l’ouverture ne change que la forme) | idem |
| Fenêtres (maquette) | `#1B1C21` / `#15161A` (mixte : clair) | `#FFFFFF` / `#FAFAFB` |
| Texte | blanc 92 % ; secondaire 72 % ; discret 60 % | noir 87 % ; secondaire 60 % |
| Inactif (tuiles, pistes) | blanc 8 % | noir 6 % |
| Accent (un seul) | `#BB4F4F` corail ; options `#3F6C7F`, `#3584E4`, `#94652A` | idem |
| Urgent | **= accent** (pas de rouge à part) | idem |
| Témoins de confidentialité | `#FFA348` sur fond orange 18 % | `#C64600` sur fond orange 14 % |
| Erreur mot de passe | `#FF7B72` | `#C01C28` |
| Ombre panneau | `0 20 50 noir 45 %` | `0 20 50 noir 18 %` |

- Police : **Adwaita Sans** (400 et 600), **Adwaita Mono** pour le terminal. Tailles : 120 (heure de l'écran de connexion), 28 (titre/heure), 18 (titre de dialogue), 15 (libellé), 13 (courant, barre), 12 (secondaire).
- Arrondis : 12 (fenêtres), 16 (blocs, sous-menus), 20 (panneaux dont le centre de contrôle et la pastille ouverte, bulles, dialogues),
  pilule (boutons du centre de contrôle, pilule d'état, pastille, champs, curseurs, interrupteurs, points).
  **Concentriques, à la Apple** : un élément posé dans un autre a pour rayon celui du contenant moins la marge qui les sépare
  (`Theme.interieur(exterieur, marge)`, 4 au minimum) : lignes des sous-pages, du lanceur et des menus, cartes et blocs dans les panneaux,
  boutons des dialogues. Aucun rayon écrit en dur : tout passe par `Theme.arrondi` ou une demi-hauteur.
- Espacements : grille de 4 px (4, 8, 12, 16, 24). Hauteurs : barre 28, pastille 32 ; 8 px entre la barre (ou la pastille) et les fenêtres, 8 px au-dessus de la pastille ; centre de contrôle : voir plus bas.
- Fond d'écran : la lune (fichier de la maquette), couleur de repli `#3F6C7F`.

## Éléments
1. **Barre complète** (28 px, opaque) : à gauche les espaces de travail en points (l'actif s'étire en pilule 22×8 ;
   au changement d'espace, l'ancienne pilule rétrécit pendant que la nouvelle s'étire, pendant l'animation du compositeur) ;
   au centre date + heure, le témoin de confidentialité, la tasse quand l'anti-veille est actif, puis le point de notification (ou la cloche barrée en Ne pas déranger) ;
   à droite une pilule Wi-Fi / son / batterie avec le pourcentage.
   Chaque zone (espaces, heure, pilule) prend un fond en pilule au survol, comme GNOME, et le garde tant que son panneau est ouvert.
   **Survol et clic** (20 déc. : le survol revient) : 400 ms de survol sur la pilule → centre de contrôle ; sur l'heure →
   notifications non lues + calendrier ; sur la pastille → son panneau (page de `Etat.pageAuto`). Ouvert au survol, le panneau se referme
   300 ms après que la souris a quitté la zone et le panneau, et ne prend le clavier qu'au premier clic ; un clic sur la zone le garde ouvert.
   Le clic gauche ouvre aussi directement ; un second clic, un clic à côté ou Échap referme. Après une bascule barre ↔ pastille,
   rien ne se rouvre au survol tant que la souris n'a pas quitté la zone.
   Clic droit sur l'heure → pastille : un panneau ouvert se ferme d'abord, puis la barre change.
   Clic du milieu (molette, ou tap à trois doigts sur le pavé tactile) sur l'heure → plein écran, ou sortie du plein écran.
2. **Mode pastille** (variante) : pas de barre. Une pastille centrée en haut (8 px du bord, 8 px jusqu'aux fenêtres) qui ne montre que l'heure,
   le témoin de confidentialité, la tasse de l'anti-veille et le point de notification (ou la cloche barrée en Ne pas déranger) ;
   sa largeur s'adapte (64 px, +21 pour le témoin, +22 pour la tasse, +24 pour le point, +22 pour la cloche).
   Clic gauche : la pastille **s'étire en panneau** (même boîte, 400 px, ressort). **Pages verticales** (20 déc., à la place des onglets,
   inspiré du centre de contrôle de l'iPhone ; planche « Pastille ouverte : en-tête fixe, pages verticales aimantées » ; module `modules/barre/PanneauPastille.qml`) :
   - **En-tête fixe**, hors du défilement : batterie (vers Mode d'alimentation) | date + heure et toutes les icônes de la pastille (témoin, tasse, point ou cloche ; à l'ouverture elles glissent depuis la pastille au rythme du ressort, puis, l'heure en place (450 ms), la date arrive en glissant de 8 px vers la gauche avec un fondu (250 ms) ; clic : refermer). Ouverte, la pastille grandit aussi de 4 px vers le haut (à 4 px du bord) : l'heure ne glisse qu'à l'horizontale ; batterie et ⏻ (32 px) sont à 4 px du haut et du bord, concentriques avec le coin | ⏻ qui ouvre un menu
     (Verrouiller, Mettre en veille, Redémarrer…, Éteindre…, Se déconnecter…). La page Réglages n'a donc plus de ligne système (ni Capture ni Paramètres).
   - Dessous, une page à la fois : 1 **Notifications** (non lues + calendrier, sans la carte du lecteur ni barre de défilement : fondu en haut et en bas),
     2 **Réglages** (centre de contrôle), 3 **Lecture** (le lecteur en grand, seulement s'il y a un lecteur MPRIS). La page affichée est `Etat.panneau`.
   - Points verticaux dans la marge droite, l'actif s'étire en pilule 6×18 ; un clic y va.
   - **Aimantation** : la molette ou les deux doigts font suivre le contenu, puis il se cale sur une page avec un léger rebond (600 ms, ~1,5 % ; 20 déc. : moitié du premier essai) ;
     petit geste (50 à 360 px) = 1 page, grand geste = 2 ; résistance aux extrémités. Une liste qui peut encore défiler défile d'abord ; ↑ ↓, Pg préc. / Pg suiv.
   - Dans une **sous-page des Réglages**, pas de changement de page (molette, glissement, flèches) et les points s'effacent.
   - **Page à l'ouverture** (`Etat.pageAuto`) : urgence → Notifications ; nouvelles depuis la dernière ouverture → Notifications ; un morceau en lecture → Lecture ;
     rouverte dans les 30 s → la dernière page vue ; sinon Réglages. Les non lues déjà vues ne comptent pas.
   - La hauteur suit la page au ressort, sans espace vide. Retour possible aux onglets : étiquette Git `pastille-onglets` (commit `14a6338`).
   Un clic sur l'heure de l'en-tête, un clic à côté ou Échap la referme (Échap ferme d'abord le menu ⏻ ou la sous-page). Clic droit → retour à la barre complète
   (même règle : le panneau se ferme d'abord) ; clic du milieu → plein écran.
   En mode pastille, le centre de contrôle de droite est désactivé. Pas d'espaces de travail dans la pastille.
3. **Bascule barre / pastille** : clic droit sur l'heure (barre) ou sur la pastille ; plus tard aussi un raccourci Hyprland.
   L'animation barre → pastille garde un écart constant et les fenêtres suivent (voir planche « Animation : barre complète → pastille »).
   **Plein écran** (`Super+Z`, ou clic du milieu sur l'heure / la pastille) : ni barre ni pastille, les fenêtres prennent la place (les gaps de Hyprland) ; la souris au bord haut
   fait revenir la barre (ou la pastille), qui repousse les fenêtres, puis repart 400 ms après la sortie. Bulles et OSD restent visibles.
   Un second `Super+Z` sort du mode. Non enregistré (planche « Mode plein écran »). La barre part et revient au rythme des fenêtres
   (250 ms sans rebond), pas avec le ressort de la pastille.
   Au démarrage de la session, la barre (ou la pastille) descend depuis le haut de la même façon, et les fenêtres descendent avec elle.
4. **Centre de contrôle = réglages rapides de GNOME, à l'identique** (gnome-shell `panel.js`, `quickSettings.js`, `status/system.js`, `_quick-settings.scss`) :
   - Panneau 400 px, marge 18, arrondi = coin des fenêtres + bordure de Hyprland (il se pose au même retrait que la bordure, qui sinon dépasse du coin), en haut à droite. Ordre : ligne système, curseurs, grille de boutons.
   - Ligne système : à gauche la batterie (« 78 % », vers les paramètres d'alimentation) ; à droite Capture d'écran, Paramètres, Verrouiller, Éteindre (boutons ronds 36 px).
     Éteindre ouvre la sous-page : Mettre en veille, Redémarrer…, Éteindre…, Se déconnecter….
   - Curseurs fins (piste 4 px remplie en accent, poignée ronde 20 px) : volume (bouton muet à gauche, flèche → sous-page Sortie son à droite),
     micro (seulement quand une appli l'utilise), luminosité.
   - Grille 2 colonnes, écart 12, boutons pilule 48 px (icône 16, titre en gras, sous-titre) ; coché = fond accent, partie flèche un peu plus claire, séparateur 1 px.
     Dans l'ordre (8 tuiles) : Wi-Fi, Bluetooth, **Énergie** (sous-titre Performance / Équilibré / Économie, coché hors Équilibré),
     Éclairage nocturne, Style sombre (coché = Sombre, décoché = Mixte ; Clair se choisit dans les paramètres, comme GNOME),
     Ne pas déranger, Mode avion, **Anti-veille** (16 déc., inspiré de Caffeine : ni verrouillage ni veille automatiques ;
     sous-titre = temps restant ; sa flèche ouvre la sous-page des durées : jusqu'à désactivation, 30 min, 1 h, 2 h ;
     choisir une durée la coche et reste sur la sous-page ; actif, une tasse s'affiche à droite de l'heure ; non enregistré).
   - **Sous-pages (écart assumé avec GNOME, façon Windows 11)** : la flèche de Wi-Fi, Bluetooth, Énergie, Anti-veille, Sortie son, et le bouton Éteindre
     ouvrent une sous-page qui remplace tout le contenu du panneau. **Au rythme de GNOME** (20 déc., « solution B ») : la vue affichée s'efface (150 ms),
     le panneau prend la nouvelle hauteur (200 ms), puis l'autre vue apparaît en fondu (150 ms) ; aucun glissement ni zoom ; pareil au retour.
     Hauteur (16 déc.) : au plus celle de la vue principale, et le panneau se réduit au contenu de la sous-page quand il est plus court (pas d'espace vide) ; au-delà, la liste défile.
     Variantes gardées dans Git : zoom-fondu (commit `a322309`), carte sous la rangée comme GNOME (« solution A », commit `ac65e01`).
     En-tête : retour ‹ + titre 20 px + interrupteur (si la tuile en a un) ; liste défilante (lignes 40 px, l'élément actif en tête, coché,
     barre de défilement) ; en pied, séparateur + « Paramètres … ». Retour par ‹ ou Échap. Pareil dans la page Réglages de la pastille.
   - La limite de charge à 80 % n'est pas dans le centre de contrôle (elle est dans les paramètres d'alimentation, comme GNOME).
5. **Dialogue d'extinction** (comme GNOME) : écran assombri à 50 %, dialogue centré 400 px. « Éteindre » / « Le système va s'éteindre
   automatiquement dans 60 secondes. » avec Annuler et Éteindre (accent). Même dialogue pour Redémarrer.
6. **Lanceur** : panneau centré 640 px, champ 64 px. Champ vide : seulement le champ. Avec une requête : résultats groupés
   (Applications, Fichiers), défilants (360 px max, barre de défilement), ligne active = accent, aide clavier en pied.
7. **Notifications** :
   - Normale : bulle 360 px en haut à droite (16 px sous la barre ; 16 px sous le bord en pastille et en plein écran) pendant 5 s, puis elle part et un point accent apparaît (barre ou pastille).
     Les non lues sont gardées et listées dans le panneau sous l'heure (défilement).
   - **Urgente** (ex. batterie 5 %) : bulle sur fond accent en haut à droite, qui **reste tant que le problème n'est pas réglé**
     (jusqu'au branchement du chargeur), en barre complète comme en pastille. Pas de bouton Ignorer ; action « Activer l'économie d'énergie ».
8. **Témoins de confidentialité** (comme GNOME) : icône orange (micro, caméra ou partage d'écran) entre l'heure et le point de notification.
9. **OSD** volume / luminosité : pilule 320×56 en bas au centre, icône + jauge, même couleur que les panneaux.
10. **Verrouillage épuré** (`WlSessionLock` ; 20 déc., planche « Verrouillage épuré » ; `modules/verrou/EcranVerrou.qml`) : **le fond d'écran seul**,
    ni heure ni notifications (sur un PC, le verrouillage vient de l'inactivité, on ne s'en sert pas pour lire).
    Souris (un vrai mouvement) ou touche : la pastille descend à sa place (8 px du haut) au ressort, avec un cadenas (Papirus `changes-prevent`) ;
    la première touche compte déjà. En saisie, un point par caractère (8 px, écart 6) remplace le cadenas ;
    à droite, un **œil** (`view-reveal` / `view-conceal`) affiche le mot de passe en clair (Adwaita Mono) ou le masque, fixé au bord droit
    (les points s'ajoutent à droite, dans le sens de l'écriture) ; flèche Verr. Maj après les points (LED du clavier).
    Erreur : vibration 400 ms, points à l'accent d'un coup (sans fondu), puis effacés (800 ms) et le cadenas revient. Succès : le cadenas s'ouvre (350 ms), puis on déverrouille.
    Le fond est décodé avant la première image (copie à la taille de l'écran de `Fond.qml`, chargement synchrone) : pas d'aplat au verrouillage.
    Saisie (21 déc.) : la pastille s'élargit **d'abord** (180 ms, sans rebond, vitesse gardée en frappe rapide), **puis** le point apparaît en fondu (150 ms) une fois la place faite ; effacé, il part tout de suite pendant que la pastille se resserre. 16 points au plus ; en clair, la largeur suit le texte. La place de la flèche Verr. Maj n'est réservée que quand elle est allumée.
    10 s sans rien, ou Échap : la pastille remonte et le champ se vide. Seul texte possible : PAM inutilisable, sous la pastille.
    Plus de bouton Éteindre à l'écran verrouillé (le bouton physique reste).
    **Entrée et sortie** (20 déc.) : bouton Verrouiller ou inactivité → la barre (ou la pastille) remonte et le fond d'écran recouvre les fenêtres en fondu (250 ms,
    dans la surface du haut, sous la barre ; la place réservée ne bouge pas), puis on verrouille sur le même fond (`Etat.verrouiller()`). Un panneau ouvert (pastille ouverte comprise) se referme d'abord, puis la barre ou la pastille remonte (21 déc.).
    Au déverrouillage, ce voile s'efface (les fenêtres réapparaissent) et la barre redescend ; en pastille, la pastille est déjà en place ; elle remonte sans rétrécir. Le voile est décodé dès le démarrage, pas au clic.
    L'IPC `verrou verrouiller` (signal lock, avant la veille) verrouille tout de suite, sans animation. La largeur suit un ressort continu (`SpringAnimation`).
11. **Mot de passe administrateur** : 20 déc., retiré du shell (il ne servait que sous Niri) ; c'est `hyprpolkitagent` qui le demande.
    La planche « Authentification » de la maquette n'est plus codée.
12. **Presse-papiers, émojis et caractères** (16 déc., `Super+V`, inspiré de Win+V de Windows 11 et de l'extension Glyphous ; planche « Presse-papiers » de la maquette) :
    panneau centré 400×520 comme le lanceur, onglets segmentés « Presse-papiers », « Émojis », « Caractères » (Ctrl+Tab), champ de recherche en pilule.
    - Presse-papiers : historique de **cliphist** (le plus récent en haut, images en miniature), cartes dont l'active est en accent ;
      épingler (Ctrl+P, gardé dans `~/.local/state/shell-fedora-niri/`, survit à « Tout effacer »), supprimer (Suppr), « Tout effacer » en pied.
    - Émojis : grille 8 colonnes, catégories en haut (Récents puis les 9 groupes Unicode, Tab pour passer à la suivante), bouton de ton de peau ;
      noms et mots-clés **en français** (CLDR), nom de l'émoji actif en pied. Caractères : même grille (ponctuation, devises, latin, grec,
      flèches, maths, nombres, formes, technique), recherche par nom anglais ou `U+…`.
    - ↵ ou clic : le panneau se ferme et le contenu est collé / inséré dans la fenêtre active (`wtype`) ; Ctrl+C copie seulement.
      Données : `outils/glyphes.py` (paquets `unicode-emoji`, `cldr-emoji-annotation`), police `google-noto-color-emoji-fonts`.
13. **Capture d'écran** (16 déc., comme GNOME, dont l'outil fait partie de gnome-shell et ne tourne pas ailleurs, plus des idées de Windows 11) :
    `Impr. écran` ou le bouton Capture du centre de contrôle.
    Zone : écran assombri à 50 % autour d'une zone **modifiable** (cadre blanc, poignées aux coins ; un bord ou un coin redimensionne,
    l'intérieur déplace, ailleurs on trace une nouvelle zone ; gardée d'une fois sur l'autre). Écran : cadre blanc autour de l'écran.
    **Disposition de Windows 11** (16 déc.) : une barre d'outils en pilule sur une ligne, en bas au centre (64 px du bord, boutons 40, marge 8) :
    Image | Vidéo (segmenté) · Zone / Écran / Fenêtre (segmenté, icônes seules) · en image Texte, pipette, pointeur ; en vidéo micro, son du PC ·
    bouton accent « Capturer » (ou « Démarrer ») · fermer. Coché = accent ; séparateurs 1×24. Fenêtre seulement en image ; Texte pas sur une fenêtre.
    Clavier : ← / →, V (vidéo), T (copier le texte), C (pipette), P (pointeur), Entrée, Échap.
    Image : `outils/capture.sh` (grim ; Fenêtre = fenêtre active, par `hyprctl activewindow`) → presse-papiers + Images › Screenshots (`xdg-user-dir`) + notification
    dont le clic ouvre le fichier (comme GNOME).
    Texte : OCR (tesseract, fra + eng) de la zone ou de l'écran → presse-papiers. Pipette : viseur, un clic copie `#rrggbb`.
    Vidéo : `outils/enregistrer.sh` (wf-recorder, micro et / ou son du PC mélangés par pactl) → Vidéos › Screencasts, notification qui ouvre la vidéo ;
    le témoin de partage d'écran de la barre s'allume pendant l'enregistrement (`Etat.enregistrementEcran`) ;
    pilule d'enregistrement (point accent qui pulse, durée, arrêt) en bas au centre ; `Impr. écran` arrête aussi.
    Animations : le fond accent des sélecteurs glisse (250 ms) ;
    éclair blanc sur la zone après une capture réussie (0,8 → 0 en 250 ms) ; compte à rebours 3, 2, 1 (120 px, chaque chiffre arrive de 1,4 à 1)
    avant la vidéo ; la pilule d'enregistrement monte en fondu.
14. **Lecteur multimédia** (18 déc., comme GNOME ; planches « Lecteur » de la maquette) : MPRIS natif de Quickshell (`Quickshell.Services.Mpris`, service `Media`).
    Carte « Lecture en cours » en tête du panneau de l'heure, au-dessus des notifications (en pastille : sa page Lecture, voir 2) :
    pochette 56 (ou une note), appli · état, titre en gras, artiste · album, ⏮ (au-delà de 3 s : début du morceau), ⏯ rond accent 40, ⏭ ;
    piste 4 px à l'accent avec les temps (cliquable si le lecteur le permet, cachée sans durée). Lecteur suivi : celui qui joue, sinon le dernier qui a joué.
    Rien dans la barre. Touches média → `qs ipc call media basculer|pause|suivant|precedent`. Pas encore tranché : note ♪ près de l'heure, OSD du morceau.
15. **Dock** (19 déc., comme le dock de GNOME ; planches « Dock » et « Lanceur : épingler au dock » de la maquette ; service `Dock`, module `modules/dock/DockEcran.qml`) :
    un par écran, en bas au centre à 8 px du bord, opaque comme les panneaux (arrondi 20), cases 48 avec icônes 36.
    **Masquage automatique** : les fenêtres vont jusqu'en bas ; la souris au bord bas fait monter le dock (250 ms sans rebond), il repart 400 ms après la sortie, et reste tant qu'un menu est ouvert ou que l'espace de travail affiché n'a aucune fenêtre (20 déc. ; pas en plein écran).
    Ordre : épinglées | applis ouvertes non épinglées | « Afficher les applications » (ouvre le lanceur en attendant une grille d'applis, plus tard).
    Points sous l'icône = fenêtres ouvertes (3 au plus) ; appli active = pilule accent 14×4 ; pulsation entre le lancement et la fenêtre ; infobulle avec le nom au survol.
    Clic : lance, ou va à la fenêtre ; sur l'appli active, passe à sa fenêtre suivante (pas de réduction sous Hyprland). Clic du milieu : nouvelle fenêtre.
    Clic droit : fenêtres (point accent sur l'active), actions du `.desktop`, Épingler / Retirer du dock, Infos de l'application (Logiciels), Quitter.
    Fenêtres par `ToplevelManager` (wlr-foreign-toplevel). Épingles dans `~/.local/state/shell-fedora-niri/dock.json`.
    Lanceur : **Ctrl+D** épingle ou retire l'appli de la ligne active (aide en pied), « Dans le dock » sur les lignes épinglées.
    Plus tard (liste des idées : `docs/dock.md`) : réordonner en glissant, badges et progression (`LauncherEntry`), grille d'applis.
16. **Écran de connexion** (18 déc., greeter Quickshell pour greetd, à la place de tuigreet) : même composition que l'ancien verrouillage
    (date, heure 120 px, avatar, nom, champ en pilule, erreur ; le champ tremble après un échec, comme GNOME) ; en bas à gauche la session
    (liste des `wayland-sessions`, Hyprland par défaut), en bas à droite Éteindre ; ‹ › quand il y a plusieurs comptes. Fondu vers le noir au lancement ; la session en sort en fondu (le fond d'écran du shell part du noir, la barre descend), sans texte entre les deux (20 déc. : sortie de la session au journal par `systemd-cat -t session`, pas de logo Hyprland).
    Code dans `greeter/` (config Quickshell à part, `Theme.qml` réduit, toujours sombre ; composants partagés par liens), lancé par greetd
    dans un Hyprland minimal (`greeter/hyprland.lua`, 20 déc., à la place de Niri ; lancé sans `start-hyprland` pour que le secours marche). Le greeter tourne sous `greetd`, qui ne lit pas `~/.config` : le shell recopie accent, fond des
    panneaux, fond d'écran et `~/.face` dans `/etc/greetd/shell-fedora-niri/theme` (`outils/greeter-sync.sh`, depuis `Theme.qml`).
    Dernier compte et dernière session : `/var/lib/greetd/shell-fedora-niri.json`. Installation : `greeter/installer.sh` (`--retour` remet tuigreet) ;
    essai sans rien installer : `outils/essai-greeter.sh` (fenêtre + faux greetd, mot de passe `test`).
    Secours : si Quickshell plante ou sur Ctrl+Alt+Retour arrière, `lancer.sh` repasse sur tuigreet ; si le script ne démarre pas, la commande de greetd passe à tuigreet.
    SELinux : greetd (`xdm_t`) lit `/etc/greetd` mais ne peut pas y exécuter : les scripts vont dans `/usr/local/bin/shell-fedora-niri-greeter*` (`bin_t`).

Pas d'icônes d'applis dans la barre, pas de widgets de bureau. La vue d'ensemble vient de Hyprland (plugin, coin actif du shell).

## Mouvement
- Ouvrir : 250 ms ; fermer : 150 ms. Fondu avec 8 px de déplacement au plus, ou échelle depuis 0,96. Les panneaux partent de l'élément cliqué.
- Pastille (largeur, point, pastille → centre de contrôle) : ressort raideur 170, amortissement 20 (≈ 2 % de dépassement, ~700 ms).
- Bulle normale : entre à droite, puis le point apparaît dans la pastille après son départ.

## Clavier et écrans
- Contour clavier : anneau 2 px couleur accent, décalé de 2 px, uniquement en navigation clavier (jamais au clic).
- Plusieurs écrans : une barre (ou une pastille) par écran ; un panneau s'ouvre sur l'écran où l'on a cliqué ;
  bulles et OSD sur l'écran actif (focus du compositeur).

## Icônes
- Shell : **toutes en Papirus symboliques** (Papirus-Dark en sombre et mixte, Papirus en clair), recolorées dans la couleur du texte
  (composant `Icone`, noms courts du shell traduits en noms Papirus).
- Applications (lanceur 32 px, notifications 40 px, fichiers 24 px) : **Papirus-Dark** en sombre et mixte, Papirus en clair
  (`sudo dnf install papirus-icon-theme`), via `IconImage` de `Quickshell.Widgets`.
- Dossiers : couleur de l'accent avec `papirus-folders` (rouge avec le corail), appliquée par `outils/dossiers-accent.py` à chaque changement d'accent
  (teinte Papirus la plus proche ; copie perso de Papirus dans `~/.local/share/icons`, sans sudo ; faite par `install.sh`).

## Code (état au 15 déc. 2026)
Tout est codé, pas encore testé sur le PC (checklist : `docs/tests.md`, config Hyprland : `docs/hyprland.md`).
- Installation : `install.sh` (paquets, matugen, Papirus, `require` dans `hyprland.lua`) ; démarrage et raccourcis : `docs/hyprland.md`.
- Cible : **Quickshell 0.2.1** (dépôts Fedora) et Qt 6.12. Imports `qs.*` ; services en singletons dans `services/`.
- Une surface par écran pour le haut (`modules/barre/Haut.qml`) : barre, pastille et panneaux, avec un masque de saisie ;
  c'est ce qui permet la transformation barre → pastille → centre de contrôle.
- Quickshell 0.2 n'a pas de module réseau : réseau par `nmcli` (+ `nmcli monitor`). À remplacer par `Quickshell.Networking` quand Fedora passera en 0.3.
- Commandes externes (paramètres, éclairage nocturne, terminal) réglables dans `~/.config/shell-fedora-niri/config.json`.
- Commandes IPC : `qs -c shell-fedora-niri ipc show`.
- Fond d'écran (15 déc.) : dessiné par le shell sur la couche du fond (`modules/fond/Fond.qml`, fondu au changement), à la place de swaybg.
  Choix **dans le lanceur** : taper « fond d'écran » ou « wallpaper » ajoute une rubrique **Wallpaper** sous Fichiers, avec tout le contenu
  de `~/Pictures/Wallpapers` (lignes comme Fichiers, miniature à la place de l'icône, « Fond d'écran actuel » en sous-titre).
  Survol ou flèches pour la ligne active ; ↵ ouvre l'image ; **Ctrl+W** en fait le fond d'écran et le lanceur reste ouvert
  (aide en pied : « Ctrl+W Définir comme fond d'écran », seulement sur une ligne Wallpaper) ; puis `matugen image` recolore.
  Pas de raccourci dédié (l'ancien outil de `Super+Maj+W` est supprimé). Dossier et commande dans `config.json`.
- Retouches du 15 déc. (12 points + plein écran) : barre 28, zones au survol, ouverture au survol, sous-pages, pastille à onglets,
  icônes Papirus. Les gaps (`gaps_out` + `border_size`) sont lus dans `hyprland.lua` pour l'écart de 8 px ; la bordure
  de la fenêtre active passe à l'accent par `hyprctl eval`.
