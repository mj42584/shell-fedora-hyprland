# Checklist de test sur le PC

Avant de commencer : appliquer [hyprland.md](hyprland.md), puis lancer le shell à la main dans un terminal
pour voir les messages : `qs -c shell-fedora-niri` (Ctrl+C pour l'arrêter).
Le shell se recharge tout seul quand un fichier `.qml` change.

**Sécurité verrouillage.** Si le shell plante pendant que l'écran est verrouillé, Hyprland garde l'écran noir
(c'est voulu). Passer sur un TTY (Ctrl+Alt+F3), puis :
`WAYLAND_DISPLAY=wayland-1 qs -c shell-fedora-niri -d` et `WAYLAND_DISPLAY=wayland-1 qs -c shell-fedora-niri ipc call verrou verrouiller`,
revenir sur la session (Ctrl+Alt+F2 en général) et taper le mot de passe.

## 1. Barre complète
- [ ] Barre de 28 px en haut de chaque écran ; 8 px entre la barre et les fenêtres.
- [ ] Au lancement du shell, la barre descend depuis le haut (plus d’apparition de gauche à droite).
- [ ] Points des espaces de travail à gauche : l'ancienne pilule rétrécit pendant que la nouvelle s'étire, pendant le changement d'espace ; un clic change d'espace.
- [ ] Date et heure au centre, à l'heure, en français (« lun. 14 déc. 15:48 »).
- [ ] Pilule Wi-Fi / son / batterie à droite, avec le pourcentage juste.
- [ ] Survol de chaque zone (espaces, heure, pilule) : fond en pilule ; il reste allumé tant que son panneau est ouvert.
- [ ] Ne pas déranger : cloche barrée à côté de l'heure, à la place du point.
- [ ] Toutes les icônes sont celles de Papirus (Papirus-Dark en sombre et mixte, Papirus en clair).
- [ ] Bordure de la fenêtre active à la couleur de l'accent (posée par `hyprctl eval`).

## 2. Centre de contrôle (clic sur la pilule)
- [ ] Clic : il s'ouvre. Survol 400 ms : il s'ouvre aussi, et se referme 300 ms après la sortie de la pilule et du panneau ; un clic sur la pilule pendant le survol le garde ouvert.
- [ ] Pareil sur l'heure (notifications) et sur la pastille ; après un clic droit (bascule), rien ne se rouvre avant d'avoir quitté la zone.
- [ ] Un second clic sur la pilule, Échap ou un clic à côté le ferme.
- [ ] Batterie à gauche ; Capture, Paramètres, Verrouiller, Éteindre à droite.
- [ ] Curseur de volume (et muet) ; flèche → sous-page Sortie son : changer de sortie marche.
- [ ] Curseur du micro visible seulement quand une appli l'utilise.
- [ ] Curseur de luminosité (portable uniquement).
- [ ] 8 tuiles : Wi-Fi, Bluetooth, Énergie (sous-titre Performance / Équilibré / Économie), Éclairage nocturne, Style sombre, Ne pas déranger, Mode avion, Anti-veille.
- [ ] Anti-veille : l'icône tasse s'affiche (sinon changer le nom dans `Icone.qml`) ; clic : coché, « Activé » ;
      flèche → sous-page des durées, « 30 minutes » : coché, on reste sur la sous-page ; sous-titre « 30 min » qui décompte, puis il se décoche tout seul ;
      actif : tasse à droite de l'heure (barre) et dans la pastille, qui s'élargit ;
      actif, `systemd-inhibit --list` montre « shell-fedora-niri » ; plus de verrouillage après 5 min ;
      le bouton Mettre en veille marche toujours.
- [ ] Flèche de Wi-Fi, Bluetooth, Énergie, bouton Éteindre : sous-page qui glisse et remplace le panneau (pas plus haute que la vue principale, réduite à son contenu, sans espace vide) ;
      retour par ‹ ou Échap ; interrupteur Wi-Fi / Bluetooth ; liste défilante, l'élément actif en tête et coché ; lien « Paramètres … ».
- [ ] Wi-Fi : connexion à un réseau connu ; Bluetooth : connexion du casque.
- [ ] Éteindre : Mettre en veille, Redémarrer…, Éteindre… (dialogue + compte à rebours, Annuler), Se déconnecter….
- [ ] Navigation au clavier (Tab) : anneau accent seulement au clavier, jamais au clic.

## 3. Notifications
- [ ] `notify-send "Test" "Bonjour"` : bulle en haut à droite 5 s, puis un point accent près de l'heure.
- [ ] En pastille et en plein écran, la bulle monte de la hauteur de la barre (16 px sous le bord de l’écran).
- [ ] Clic sur l'heure : non lues + calendrier ; le point s'éteint ; Tout effacer ; croix d'une notification.
- [ ] `notify-send -u critical "Urgent" "Reste affichée"` : bulle accent qui reste.
- [ ] Ne pas déranger : plus de bulle normale, l'urgente passe quand même.
- [ ] Batterie ≤ 5 % sur batterie : bulle « Batterie très faible » qui part au branchement du chargeur.

## 4. OSD et lanceur
- [ ] Touches volume : pilule en bas au centre, disparaît après 1,5 s ; muet affiche « Muet ».
- [ ] Touches luminosité : idem.
- [ ] `Super+D` : champ seul ; taper « fi » : Applications puis Fichiers ; ↑↓, Entrée, Échap.
- [ ] Impr. écran (ou Capture dans le centre de contrôle) : écran assombri autour de la zone, barre d'outils sur une ligne en bas au centre ; ← / →, V, T, C, P, Entrée, Échap.
- [ ] Zone : tirer un coin ou un bord la redimensionne, l'intérieur la déplace, ailleurs on en trace une nouvelle ; un simple clic la garde.
- [ ] Image (zone, écran, fenêtre) : ni l'outil ni le voile dans l'image ; presse-papiers, Images › Screenshots, nom « Capture d’écran du … » (fenêtre comprise) ; un clic sur la notification ouvre l'image.
- [ ] Vidéo : Fenêtre grisée ; compte à rebours 3, 2, 1 ; pilule avec la durée en bas ; arrêt (bouton ou Impr. écran) → fichier lisible dans Vidéos › Screencasts ; témoin orange de partage d'écran dans la barre pendant l'enregistrement ; un clic sur la notification ouvre la vidéo.
- [ ] Son : micro seul, son du PC seul, les deux, aucun ; après l'arrêt, plus de sortie « Capture » dans `pactl list short sinks`.
- [ ] Texte : une zone avec du texte → collé tel quel ailleurs ; une zone sans texte → « Aucun texte trouvé ».
- [ ] Pipette : viseur, un clic sur un pixel → « #rrggbb » dans le presse-papiers ; Échap annule.
- [ ] Animations : fond accent qui glisse, éclair après une capture, chiffres du compte à rebours, point qui pulse.

## 5. Pastille et plein écran
- [ ] Clic droit sur l'heure de la barre : bascule animée barre → pastille ; les fenêtres suivent. Clic droit sur la pastille : retour à la barre.
- [ ] Clic du milieu (ou tap à trois doigts) sur l'heure ou la pastille : plein écran ; pareil pour en sortir quand la barre est revenue.
- [ ] Panneau ouvert pendant la bascule : il se ferme d'abord, puis la barre change ; il ne se rouvre pas tant que la souris ne sort pas.
- [ ] Le choix reste après `qs` relancé (`~/.config/shell-fedora-niri/config.json`).
- [ ] Pastille : 8 px au-dessus et 8 px au-dessous jusqu'aux fenêtres.
- [ ] Pastille ouverte (pages verticales) : en-tête fixe batterie | date + heure | ⏻ ; le menu ⏻ s'ouvre et ses lignes marchent ; Échap le ferme d'abord.
- [ ] Molette, puis deux doigts : le contenu suit, se cale sur une page avec un léger rebond ; petit geste = 1 page, grand = 2 ; pas de saut de deux pages avec un cran de molette.
- [ ] La liste des notifications défile d'abord (fondu en haut / en bas, pas de barre) ; en bout de liste, la molette change de page.
- [ ] Dans une sous-page des Réglages (Wi-Fi…), ni molette ni ↑ ↓ ne changent de page ; les points disparaissent.
- [ ] Page à l'ouverture : nouvelle notification → Notifications ; musique en cours sans rien de neuf → Lecture ; rien → Réglages ; rouverte dans les 30 s → la dernière page.
- [ ] Page Lecture : pochette, ⏮ ⏯ ⏭, progression, volume du lecteur, « Sortie son » ouvre la sous-page des Réglages ; deux lecteurs → choix en bas.
- [ ] Elle montre l'heure, le témoin, le point (ou la cloche) ; sa largeur s'adapte.
- [ ] Clic gauche : elle s'étire en panneau (ressort), l'heure reste en haut ; onglet Notifications s'il y a des non lues, sinon Réglages.
- [ ] Onglets au clic ou avec ← → ; le contenu glisse et la hauteur suit ; sous-pages aussi dans Réglages ; Échap.
- [ ] `Super+Z` : la barre (ou la pastille) part et les fenêtres montent ; souris au bord haut : elle revient et repousse les fenêtres,
      puis repart 400 ms après la sortie ; bulles et OSD toujours visibles ; second `Super+Z` : retour normal.

## 6. Finitions
- [ ] Verrouillage : bouton Verrouiller → le fond d'écran seul (rien ne s'affiche tant qu'on ne bouge pas la souris).
- [ ] Bouger la souris : la pastille descend avec le cadenas ; 10 s sans rien (ou Échap) : elle remonte.
- [ ] Taper sans bouger la souris : la pastille descend et le premier caractère est déjà un point.
- [ ] L'œil affiche / masque le mot de passe ; en tapant vite, il reste entier à droite pendant l'élargissement.
- [ ] Verr. Maj : la flèche apparaît après les points (sinon : `ls /sys/class/leds/` montre-t-il un `…::capslock` ?).
- [ ] Mot de passe faux : vibration, points à l'accent, puis effacés ; juste : le cadenas s'ouvre, puis le bureau.
- [ ] Verrouiller (menu ou centre de contrôle) : la barre remonte et le fond recouvre les fenêtres en fondu, puis l'écran verrouillé, sans à-coup.
- [ ] Déverrouiller : le fond s'efface sur les fenêtres et la barre redescend ; en pastille, la pastille reste en place.
- [ ] En tapant vite, la pastille s'élargit d'un seul mouvement (pas d'à-coups).
- [ ] Icônes Papirus présentes : `changes-prevent`, `changes-allow`, `view-reveal`, `view-conceal` (symboliques).
- [ ] Après 5 min sans rien toucher, l'écran se verrouille (swayidle), sauf si l'anti-veille est actif.
- [ ] `pkexec true` : la fenêtre de mot de passe de hyprpolkitagent s'ouvre.
- [ ] Témoins : orange près de l'heure pendant un appel micro, la caméra, un partage d'écran.
- [ ] Deux écrans : une barre chacun ; bulles, OSD et lanceur sur l'écran qui a le focus.
- [ ] Fond d'écran : au démarrage la lune (ou le fond choisi) apparaît en fondu, swaybg n'est plus lancé ;
      dans le lanceur, « fond d'écran » ou « wallpaper » : rubrique Wallpaper sous Fichiers, tout `~/Pictures/Wallpapers` avec miniatures ;
      survol ou flèches ; en pied « Ctrl+W Définir comme fond d'écran » ; Ctrl+W change le fond en fondu, le lanceur reste ouvert,
      puis l'accent suit (matugen) ; ↵ ouvre l'image ; le fond suit au verrouillage.
- [ ] matugen : générer `couleurs.json` (voir `matugen/README.md`) ; l'accent et les fonds suivent.

## 7. Presse-papiers, émojis et caractères (`Super+V`)
- [ ] Copier deux textes et une image (capture d'écran), puis `Super+V` : panneau centré, onglet Presse-papiers,
      le plus récent en haut, l'image en miniature.
- [ ] ↑↓ puis ↵ (ou clic) : le panneau se ferme et l'élément est collé dans la fenêtre active (wtype) ;
      Ctrl+C le copie seulement ; Suppr ou la corbeille le supprime ; la recherche filtre les textes.
- [ ] Épingle (ou Ctrl+P) : l'élément passe en tête, garde son épingle accent ; « Tout effacer » vide le reste,
      l'épinglé reste, même après un redémarrage du shell.
- [ ] Ctrl+Tab : onglet Émojis, le contenu arrive en fondu avec un léger glissement (pareil en changeant de catégorie) ; grille en couleur (police Noto Color Emoji), catégories en haut, Tab pour la suivante ;
      flèches pour se déplacer, nom en français en pied ; « coeur » ou « chat » trouve les bons émojis ; ↵ insère l'émoji.
- [ ] Main du bouton de ton : chaque clic change le ton ; 👋 et les autres mains suivent ; la catégorie Récents se remplit.
- [ ] Onglet Caractères : « arrow » ou « U+2192 » trouve →, « euro » trouve € ; ↵ insère le caractère.
- [ ] Un second `Super+V`, Échap ou un clic à côté ferme ; `Super+D` ferme le panneau et ouvre le lanceur.
- [ ] Dans un terminal (Ctrl+Maj+V pour coller), les émojis et caractères s'insèrent bien ; l'historique
      se colle avec Ctrl+V : noter si le terminal ne le prend pas.

## 8. Lecteur multimédia (MPRIS)
- [ ] Lancer une musique (Spotify, Firefox, VLC…) : une carte « Lecture en cours » apparaît en tête du panneau de l'heure, au-dessus des notifications (en pastille : la page Lecture).
- [ ] Pochette, titre, artiste justes ; sans pochette, une note de musique.
- [ ] ⏯ met en pause et reprend ; ⏭ passe au suivant ; ⏮ revient au début après 3 s, sinon au morceau précédent.
- [ ] La barre de progression avance chaque seconde ; un clic dessus déplace la lecture (si le lecteur le permet). Radio sans durée : pas de barre.
- [ ] En pause, la carte reste ; l'appli fermée, la carte disparaît.
- [ ] Touches Lecture/Pause, Suivant, Précédent, Arrêt du clavier (aussi écran verrouillé). Si rien ne se passe : un raccourci de la config Hyprland ne prend-il pas déjà ces touches (`playerctl`) ?
- [ ] Deux lecteurs : la carte suit celui qui joue.

## 9. Dock
- [ ] Au démarrage, pas de dock : la souris tout en bas, au centre, le fait monter ; il repart 400 ms après qu'elle l'a quitté.
- [ ] Firefox, Fichiers et Terminal (Ptyxis) sont épinglés ; une appli ouverte non épinglée s'ajoute après un trait ; le bouton à neuf points ouvre le lanceur.
- [ ] Points sous les applis ouvertes (un par fenêtre, 3 au plus), pilule accent sous l'appli active ; l'icône pulse entre le clic et l'ouverture.
- [ ] Clic sur une appli ouverte : sa fenêtre prend le focus, même sur un autre espace ; second clic : fenêtre suivante. Clic du milieu : nouvelle fenêtre.
- [ ] Clic droit : liste des fenêtres, actions (Firefox : « Nouvelle fenêtre de navigation privée »), Épingler / Retirer du dock, Quitter ; Échap ou un clic à côté ferme le menu.
- [ ] Lanceur : taper « thun », Ctrl+D épingle Thunderbird (aide en pied « Épingler au dock ») ; la ligne affiche « Dans le dock » ; Ctrl+D de nouveau le retire. Les épingles restent après un redémarrage du shell.
- [ ] Deux écrans : un dock par écran.

## 10. Assistant de mise à jour
Après un `git pull`, relancer `install.sh` une fois (commande `shell-maj`, entrée du lanceur).
- [ ] Lanceur : « Mises à jour du shell » ouvre les paramètres du shell à la page « Mises à jour » ; Échap ferme la fenêtre.
- [ ] `shell-maj` dans un terminal : les cinq briques avec leur version (sinon : dire laquelle manque).
- [ ] « Bloquer les briques du shell dans dnf » : un seul mot de passe, puis `sudo dnf upgrade --assumeno` ne propose plus Hyprland, Quickshell, matugen ni Papirus
      (un message « Problem: … hyprutils » est normal). Mot de passe annulé : l'interrupteur revient.
- [ ] Mode Sûr avec une mise à jour du shell : la pastille disparaît une ou deux secondes, la fenêtre revient seule et finit sur « Mis à jour, le shell marche ».
- [ ] « Revenir en arrière » : la version d'avant revient (`shell-maj` pour vérifier).
- [ ] Mise à jour de Hyprland : après la reconnexion, « Vue d'ensemble à recompiler » s'affiche ; son bouton ouvre un terminal, et `Super+O` remarche.
- [ ] Fermer la session n'est pas nécessaire pour les autres briques.

## 11. Paramètres du shell : fond d'écran
Après un `git pull`, relancer `install.sh` une fois (zenity, entrée du lanceur), puis fermer et rouvrir la session.
- [ ] La roue dentée de la pastille ouverte, à gauche de ⏻, ferme la pastille et ouvre une fenêtre flottante au centre ; pareil avec « Paramètres du shell » dans le lanceur.
- [ ] Un clic sur une image change le fond et les couleurs du shell ; la coche suit.
- [ ] « Choisir une image… » ouvre le sélecteur de fichiers ; une image hors du dossier devient le fond et apparaît en tête de la grille.
- [ ] « Changer… » : la grille montre les images du nouveau dossier, le lanceur (« wallpaper ») aussi.
- [ ] « Adapter les couleurs au fond » éteint : le shell reprend le corail et les panneaux d'origine, et changer de fond ne touche plus aux couleurs ; rallumé, elles reviennent.
- [ ] Après un redémarrage de la session, le fond, le dossier et ce réglage sont gardés.

## À me signaler
Les messages `WARN` ou `ERROR` du terminal, et une capture de ce qui ne ressemble pas à la maquette.
