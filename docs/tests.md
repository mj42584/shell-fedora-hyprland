# Checklist de test sur le PC

Avant de commencer : appliquer [hyprland.md](hyprland.md), puis lancer le shell à la main dans un terminal
pour voir les messages : `qs -c shell-fedora-hyprland` (Ctrl+C pour l'arrêter).
Le shell se recharge tout seul quand un fichier `.qml` change.

**Sécurité verrouillage.** Si le shell plante pendant que l'écran est verrouillé, Hyprland garde l'écran noir
(c'est voulu). `outils/gardien.sh` le relance et il reprend le verrou tout seul (`allow_session_lock_restore`) ; après trois échecs, `swaylock` prend sa place.
- [ ] Tuer le shell (`pkill -KILL -x qs`, ou `quickshell`) : il revient en quelques secondes, les applis restent ouvertes.
- [ ] Le tuer trois fois de suite, dès qu'il revient : message de Hyprland, puis `loginctl lock-session` affiche l'écran uni de `swaylock` et son anneau, que le mot de passe ouvre. `outils/gardien.sh` relance ensuite le shell.

Si rien ne revient : passer sur un TTY (Ctrl+Alt+F3), puis :
`WAYLAND_DISPLAY=wayland-1 HYPRLAND_INSTANCE_SIGNATURE=$(ls -t $XDG_RUNTIME_DIR/hypr | head -1) qs -c shell-fedora-hyprland -d`,
revenir sur la session (Ctrl+Alt+F2 en général) et taper le mot de passe.

## 1. Pastille et plein écran
- [ ] Une pastille par écran, en haut au centre : 8 px au-dessus, 8 px au-dessous jusqu'aux fenêtres. Au lancement, elle descend depuis le haut.
- [ ] Elle montre l'heure, le témoin orange, la tasse, le point (ou la cloche barrée en Ne pas déranger) ; sa largeur s'adapte.
- [ ] Survol 400 ms, ou clic : elle s'étire en panneau (ressort). Ouverte au survol, elle se referme 300 ms après la sortie, sauf si on a cliqué. Second clic, Échap ou clic à côté : elle se ferme.
- [ ] Clic droit, ou clic du milieu (tap à trois doigts) : plein écran, et retour ; rien ne se rouvre tant que la souris n'est pas sortie.
- [ ] `Super+Z` : la pastille part et les fenêtres montent ; souris au bord haut : elle revient et repousse les fenêtres,
      puis repart 400 ms après la sortie ; bulles et OSD toujours visibles ; second `Super+Z` : retour normal. Le mode est gardé au redémarrage.
- [ ] En-tête fixe batterie | date + heure | ⚙ ⏻ ; le menu ⏻ s'ouvre et ses lignes marchent (Verrouiller, Mettre en veille, Redémarrer…, Éteindre… avec compte à rebours et Annuler, Se déconnecter…) ; Échap le ferme d'abord.
- [ ] Molette, puis deux doigts : le contenu suit, se cale sur une page avec un léger rebond ; petit geste = 1 page, grand = 2 ; pas de saut de deux pages avec un cran de molette.
- [ ] La liste des notifications défile d'abord ; en bout de liste, la molette change de page.
- [ ] Dans une sous-page des Réglages (Wi-Fi…), ni molette ni ↑ ↓ ne changent de page ; les points disparaissent.
- [ ] Page à l'ouverture : nouvelle notification → Notifications ; musique en cours sans rien de neuf → Lecture ; rien → Réglages ; rouverte dans les 30 s → la dernière page.
- [ ] Page Lecture : pochette, ⏮ ⏯ ⏭, progression, volume du lecteur, « Sortie son » ouvre la sous-page des Réglages ; deux lecteurs → choix en bas.
- [ ] Toutes les icônes sont celles de Papirus (Papirus-Dark en sombre et mixte, Papirus en clair).
- [ ] Bordure de la fenêtre active à la couleur de l'accent (posée par `hyprctl eval`).
- [ ] Kitty ouvert : changer d'accent ou de palette le recolore en 2 s (fond, curseur, onglets), sans le relancer.

## 2. Réglages rapides (page de la pastille)
- [ ] Curseur de volume (et muet) ; flèche → sous-page Sortie son : changer de sortie marche.
- [ ] Curseur du micro visible seulement quand une appli l'utilise.
- [ ] Curseur de luminosité (portable uniquement).
- [ ] 8 tuiles : Wi-Fi, Bluetooth, Énergie (sous-titre Performance / Équilibré / Économie), Éclairage nocturne, Style sombre, Ne pas déranger, Mode avion, Anti-veille.
- [ ] Anti-veille : l'icône tasse s'affiche (sinon changer le nom dans `Icone.qml`) ; clic : coché, « Activé » ;
      flèche → sous-page des durées, « 30 minutes » : coché, on reste sur la sous-page ; sous-titre « 30 min » qui décompte, puis il se décoche tout seul ;
      actif : tasse dans la pastille, qui s'élargit ;
      actif, `systemd-inhibit --list` montre « shell-fedora-hyprland » ; plus de verrouillage après 5 min ;
      le bouton Mettre en veille marche toujours.
- [ ] Flèche de Wi-Fi, Bluetooth, Énergie : sous-page en fondu qui remplace la page (pas plus haute que la vue principale, réduite à son contenu, sans espace vide) ;
      retour par ‹ ou Échap ; interrupteur Wi-Fi / Bluetooth ; liste défilante, l'élément actif en tête et coché ; lien « Paramètres … ».
- [ ] Bluetooth : connexion du casque.
- [ ] Wi-Fi : la liste se remplit à l'ouverture ; connexion à un réseau connu (« Connexion… » puis « Connecté ») ; Annuler revient au réseau d'avant ; Se déconnecter ; « Paramètres réseau » ouvre la page Réseau.
- [ ] Wi-Fi, mauvais mot de passe de plus de 8 caractères : refusé en quelques secondes, le texte reste ; Annuler : le réseau n'est pas gardé et l'ancien revient.
- [ ] Page Réseau des paramètres : réseaux à portée (se connecter, annuler, se déconnecter, comme dans le panneau) ; réseaux enregistrés, ceux hors de portée compris ; Oublier.
- [ ] Connexion auto coupée sur un réseau : il n'est plus rejoint tout seul (Wi-Fi coupé puis rallumé) ; remise, il l'est.
- [ ] Réseau masqué (partage de connexion du téléphone, nom caché) : mauvais mot de passe refusé et rien n'est gardé ; bon : connecté, et rejoint tout seul ensuite.
- [ ] Page Réseau, Détails : IP, passerelle, DNS et MAC justes, et le bouton copie. Partager : un téléphone rejoint le réseau avec le QR code ; le mot de passe copié n'est pas dans `Super+V`. nmtui s'ouvre dans le terminal.
- [ ] Sans Internet (box débranchée d'Internet, paquet `NetworkManager-config-connectivity-fedora` installé) : « Connecté · sans Internet » en quelques minutes ; Wi-Fi d'hôtel : notification, la page s'ouvre.
- [ ] Ethernet : câble branché, la tuile devient « Ethernet », la vitesse est dans la liste ; Se déconnecter, puis reprendre ; débranché, la tuile revient au Wi-Fi.
- [ ] Mode avion depuis la tuile et depuis la touche du clavier : la tuile suit.
- [ ] Wi-Fi protégé inconnu : l'œil affiche / masque le mot de passe, la frappe continue après le clic ; annulé puis rouvert, le champ est vide et masqué.
- [ ] Navigation au clavier (Tab) : anneau accent seulement au clavier, jamais au clic.

## 3. Notifications
- [ ] `notify-send "Test" "Bonjour"` : bulle en haut à droite 5 s, puis un point accent près de l'heure.
- [ ] La croix est toujours là, sans survol ; elle ferme la bulle et la notification n'est plus dans la liste. En plein écran, la bulle monte (16 px sous le bord).
- [ ] Page Notifications : non lues + calendrier ; le point s'éteint ; une croix par notification ; « Tout effacer ».
- [ ] `notify-send -u critical "Urgent" "Reste affichée"` : bulle accent qui reste ; sa croix la range dans la pastille, le point reste allumé.
- [ ] Ne pas déranger : plus de bulle normale, l'urgente passe quand même.
- [ ] `notify-send -e "Passagère"` : bulle, puis plus rien dans la liste ni de point. Six `notify-send` d'affilée : quatre bulles au plus, les six dans la liste.
- [ ] Batterie à 20 % sur batterie : notification « Batterie faible », une seule fois, qui part au branchement du chargeur.
- [ ] Batterie ≤ 5 % sur batterie : bulle « Batterie presque vide » qui part au branchement du chargeur.

## 4. OSD et lanceur
- [ ] Touches volume : pilule en bas au centre, disparaît après 1,5 s ; muet affiche « Muet ».
- [ ] Touches luminosité : idem.
- [ ] `Super+D` : la grille (applis du dock, souvent utilisées après quelques lancements, puis toutes) ; ↑ ↓ ← →, Entrée ; la liste défile avec le choix.
- [ ] Tab, Maj+Tab ou un clic : catégories. Signaler une appli mal classée.
- [ ] Taper « fi » : Applications puis Fichiers ; « editeur » trouve « Éditeur de texte » ; Échap efface, puis ferme.
- [ ] ⚙ du lanceur : ouvre ses paramètres.
- [ ] Sources (paquet `qalculate` installé) : `12*8`, `20 usd en eur`, ↵ copie ; un favori de Firefox et un de Chrome ; « verrouiller » ; « wifi » ouvre la sous-page ; le titre d'une fenêtre ouverte : ↵ y va ;
      `> htop` ouvre un terminal ; Ctrl+↵ cherche sur Google et va à la fenêtre du navigateur, même sur un autre espace (pareil avec un favori). Chaque interrupteur des paramètres du lanceur retire sa source.
- [ ] Impr. écran : écran assombri autour de la zone, barre d'outils sur une ligne en bas au centre ; ← / →, V, T, C, P, Entrée, Échap.
- [ ] Zone : tirer un coin ou un bord la redimensionne, l'intérieur la déplace, ailleurs on en trace une nouvelle ; un simple clic la garde.
- [ ] Image (zone, écran, fenêtre) : ni l'outil ni le voile dans l'image ; presse-papiers, Images › Screenshots, nom « Capture d’écran du … » (fenêtre comprise) ; un clic sur la notification ouvre l'image.
- [ ] Vidéo : Fenêtre grisée ; compte à rebours 3, 2, 1 ; pilule avec la durée en bas ; arrêt (bouton ou Impr. écran) → fichier lisible dans Vidéos › Screencasts ; témoin orange de partage d'écran dans la pastille pendant l'enregistrement ; un clic sur la notification ouvre la vidéo.
- [ ] Son : micro seul, son du PC seul, les deux, aucun ; après l'arrêt, plus de sortie « Capture » dans `pactl list short sinks`.
- [ ] Texte : une zone avec du texte → collé tel quel ailleurs ; une zone sans texte → « Aucun texte trouvé ».
- [ ] Pipette : viseur, un clic sur un pixel → « #rrggbb » dans le presse-papiers ; Échap annule.
- [ ] Plein écran : ouvrir la pastille puis en sortir la souris : elle se referme en pastille, contenu effacé, puis remonte.
- [ ] Animations : fond accent qui glisse (capture, paramètres, onglets de `Super+V`), éclair après une capture, chiffres du compte à rebours, point qui pulse.

## 5. Finitions
- [ ] Verrouillage : bouton Verrouiller → le fond d'écran seul (rien ne s'affiche tant qu'on ne bouge pas la souris).
- [ ] Bouger la souris : la pastille descend avec le cadenas ; 10 s sans rien (ou Échap) : elle remonte.
- [ ] Taper sans bouger la souris : la pastille descend et le premier caractère est déjà un point.
- [ ] L'œil affiche / masque le mot de passe ; en tapant vite, il reste entier à droite pendant l'élargissement.
- [ ] Verr. Maj actif : un rond orange à côté du cadenas dès le réveil, puis avant l'œil pendant la saisie ; il part quand on l'éteint.
- [ ] Mot de passe faux : vibration, points à l'accent, puis effacés ; juste : le cadenas s'ouvre, puis le bureau.
- [ ] Verrouiller (menu ⏻) : la pastille remonte et le fond recouvre les fenêtres en fondu, puis l'écran verrouillé, sans à-coup.
- [ ] `Super+L` : pareil (relancer `install.sh` une fois pour l'ajouter à une installation déjà faite).
- [ ] Anti-veille activée pour 1 minute (`ipc call antiveille activer 1`), verrouillage après 2 minutes, sans rien toucher : l'écran se verrouille environ 3 minutes après.
- [ ] Déverrouiller : le fond s'efface sur les fenêtres, la pastille reste en place.
- [ ] En tapant vite, la pastille s'élargit d'un seul mouvement (pas d'à-coups).
- [ ] Icônes Papirus présentes : `changes-prevent`, `changes-allow`, `view-reveal`, `view-conceal` (symboliques).
- [ ] Après 5 min sans rien toucher, l'écran se verrouille (`pgrep -a swayidle` : un seul), sauf si l'anti-veille est actif ; il est aussi verrouillé au réveil après une mise en veille.
- [ ] `pkexec true` : la fenêtre de mot de passe de hyprpolkitagent s'ouvre.
- [ ] Témoins : orange près de l'heure pendant un appel micro, la caméra, un partage d'écran.
- [ ] Deux écrans : une pastille chacun ; bulles, OSD et lanceur sur l'écran qui a le focus.
- [ ] Fond d'écran : au démarrage la lune (ou le fond choisi) apparaît en fondu, swaybg n'est plus lancé ;
      dans le lanceur, « fond d'écran » ou « wallpaper » : rubrique Wallpaper sous Fichiers, tout `~/Pictures/Wallpapers` avec miniatures ;
      survol ou flèches ; en pied « Ctrl+W Définir comme fond d'écran » ; Ctrl+W change le fond en fondu, le lanceur reste ouvert,
      puis l'accent suit (matugen) ; ↵ ouvre l'image ; le fond suit au verrouillage.
- [ ] matugen : générer `couleurs.json` (voir `matugen/README.md`) ; l'accent et les fonds suivent.

## 6. Presse-papiers, émojis et caractères (`Super+V`)
- [ ] Copier deux textes et une image (capture d'écran), puis `Super+V` : panneau centré, onglet Presse-papiers,
      le plus récent en haut, l'image en miniature.
- [ ] ↑↓ puis ↵ (ou clic) : le panneau se ferme et l'élément est collé dans la fenêtre active (wtype) ;
      Ctrl+C le copie seulement ; Suppr ou la corbeille le supprime ; la recherche filtre les textes.
- [ ] Épingle (ou Ctrl+P) : l'élément passe en tête, garde son épingle accent ; « Tout effacer » vide le reste,
      l'épinglé reste, même après un redémarrage du shell.
- [ ] Ctrl+Tab : onglet Émojis, le contenu arrive en fondu avec un léger glissement (pareil en changeant de catégorie) ; grille en couleur (police Noto Color Emoji), catégories en haut, Tab pour la suivante ;
      flèches pour se déplacer, nom en français en pied ; « coeur » ou « chat » trouve les bons émojis ; ↵ insère l'émoji (dans Chrome et dans un terminal).
- [ ] Main du bouton de ton : chaque clic change le ton ; 👋 et les autres mains suivent ; la catégorie Récents se remplit.
- [ ] Onglet Caractères : « arrow » ou « U+2192 » trouve →, « euro » trouve € ; ↵ insère le caractère.
- [ ] Un second `Super+V`, Échap ou un clic à côté ferme ; `Super+D` ferme le panneau et ouvre le lanceur.
- [ ] Dans un terminal, dans Firefox et dans Chrome : un texte de l'historique et un émoji se collent.

## 7. Lecteur multimédia (MPRIS)
- [ ] Lancer une musique (Spotify, Firefox, VLC…) : la page Lecture apparaît dans la pastille.
- [ ] Pochette, titre, artiste justes ; sans pochette, une note de musique.
- [ ] ⏯ met en pause et reprend ; ⏭ passe au suivant ; ⏮ revient au début après 3 s, sinon au morceau précédent.
- [ ] La barre de progression avance chaque seconde ; un clic dessus déplace la lecture (si le lecteur le permet). Radio sans durée : pas de barre.
- [ ] En pause, la page reste ; l'appli fermée, elle disparaît.
- [ ] Touches Lecture/Pause, Suivant, Précédent, Arrêt du clavier (aussi écran verrouillé). Si rien ne se passe : un raccourci de la config Hyprland ne prend-il pas déjà ces touches (`playerctl`) ?
- [ ] Deux lecteurs : la page suit celui qui joue.

## 8. Dock
- [ ] Au démarrage, pas de dock : la souris tout en bas, au centre, le fait monter ; il repart 400 ms après qu'elle l'a quitté.
- [ ] Firefox, Fichiers et kitty sont épinglés ; une appli ouverte non épinglée s'ajoute après un trait ; le bouton à neuf points ouvre le lanceur.
- [ ] Points sous les applis ouvertes (un par fenêtre, 3 au plus), pilule accent sous l'appli active ; l'icône pulse entre le clic et l'ouverture.
- [ ] Clic sur une appli ouverte : sa fenêtre prend le focus, même sur un autre espace ; second clic : fenêtre suivante. Clic du milieu : nouvelle fenêtre.
- [ ] Clic droit : liste des fenêtres, actions (Firefox : « Nouvelle fenêtre de navigation privée »), Épingler / Retirer du dock, Quitter ; Échap ou un clic à côté ferme le menu.
- [ ] Lanceur : taper « thun », Ctrl+D épingle Thunderbird (aide en pied « Épingler au dock ») ; la ligne affiche « Dans le dock » ; Ctrl+D de nouveau le retire. Les épingles restent après un redémarrage du shell.
- [ ] Deux écrans : un dock par écran.

### Sélecteur de tâches (`Alt+Tab`)
Essai automatique du focus et de l'ordre, dans une fenêtre à part : `outils/essai-alttab.sh`.
Après un `git pull`, relancer `install.sh` une fois (il ajoute les raccourcis). `hyprctl globalshortcuts` doit lister cinq `shell-fedora-hyprland:…`.
- [ ] Alt+Tab très court : la fenêtre d'avant revient, rien ne s'affiche ; de nouveau : retour. Aussi en relâchant Alt avant Tab.
- [ ] Alt gardé : le panneau se montre ; Tab et Maj+Tab avancent et reculent, ← → aussi ; relâcher Alt y va ; Échap ne change rien.
- [ ] Deux fenêtres de la même appli : leurs titres sont dessous, Alt+² passe de l'une à l'autre.
- [ ] Vers une fenêtre d'un autre espace, puis d'un autre écran : elle prend bien le focus et le garde.
- [ ] Firefox : son menu ne s'ouvre pas en relâchant Alt.

## 9. Assistant de mise à jour
Après un `git pull`, relancer `install.sh` une fois (commande `shell-maj`, entrée du lanceur).
- [ ] Lanceur : « Mises à jour du shell » ouvre les paramètres du shell à la page « Mises à jour » ; Échap ferme la fenêtre.
- [ ] `shell-maj` dans un terminal : les cinq briques avec leur version (sinon : dire laquelle manque).
- [ ] « Bloquer les briques du shell dans dnf » : un seul mot de passe, puis `sudo dnf upgrade --assumeno` ne propose plus Hyprland, Quickshell, matugen ni Papirus
      (un message « Problem: … hyprutils » est normal). Mot de passe annulé : l'interrupteur revient.
- [ ] Mode Sûr avec une mise à jour du shell : la pastille disparaît une ou deux secondes, la fenêtre revient seule et finit sur « Mis à jour, le shell marche ».
- [ ] « Revenir en arrière » : la version d'avant revient (`shell-maj` pour vérifier).
- [ ] `Super+↑` / `Super+↓` : espace précédent / suivant, sans boucler ; après le dernier, un seul espace vide.
- [ ] Coin actif : y pousser la souris ouvre la vue ; y rester ne fait rien ; en sortir et y revenir la referme.
- [ ] Vue d'ensemble : `Super+O` et le coin actif marchent après `install.sh`, puis après une mise à jour de Hyprland (message « compilation… » à la connexion).
- [ ] Avec `hyprpm`, mise à jour de Hyprland : après la reconnexion, « Vue d'ensemble à recompiler » s'affiche ; son bouton ouvre un terminal, et `Super+O` remarche.
- [ ] Fermer la session n'est pas nécessaire pour les autres briques.

## 10. Paramètres du shell
Après un `git pull`, relancer `install.sh` une fois (zenity, entrée du lanceur), puis fermer et rouvrir la session.
- [ ] La roue dentée de la pastille ouverte, à gauche de ⏻, ferme la pastille et ouvre la fenêtre des paramètres, rangée avec les autres (pas flottante) ; colonne étroite (moins de 820 px) : les rubriques n'ont plus que leurs icônes ; pareil avec « Paramètres du shell » dans le lanceur.
- [ ] Un clic sur une image change le fond et les couleurs du shell ; la coche suit.
- [ ] « Choisir une image… » ouvre le sélecteur de fichiers ; une image hors du dossier devient le fond et apparaît en tête de la grille.
- [ ] « Changer… » : la grille montre les images du nouveau dossier, le lanceur (« wallpaper ») aussi.
- [ ] Couleurs : les trois thèmes ; « Palettes » et « Personnalisées » : le shell change aussitôt, et changer de fond ne touche plus aux couleurs ; « Fond d'écran » : elles reviennent.
- [ ] Couleurs personnalisées : « Changer… » ouvre le sélecteur de couleur, pour l'accent et pour les panneaux ; « Par défaut » remet les panneaux d'origine.
- [ ] Pastille : « Clavier seulement » en plein écran : le bord haut ne fait plus rien, `Super+Z` la ramène ; « Ouvrir au survol » et « Ouvrir et fermer au clic gauche » éteints chacun à leur tour (éteindre le second rallume le premier) ; clic gauche éteint : cliquer sur l'heure de la pastille ouverte ne la referme pas ; délai du survol ; première page.
- [ ] Dock : « Toujours visible » laisse 8 px entre les fenêtres et lui ; taille ; premier écran seulement ; avancer et retirer une appli (aussi avec une épinglée désinstallée) ; dock retiré : la liste des épinglées reste ; un seul écran : pas de ligne « Écrans ».
- [ ] Notifications : durée, et position sous la pastille (à droite tant que la pastille est ouverte).
- [ ] Verrouillage après 2 minutes : `pgrep -a swayidle` montre `timeout 120` ; mise en veille après 15 minutes.
- [ ] Écran éteint après 10 minutes (réglable), rallumé au premier mouvement.
- [ ] Icônes et curseur : choisir un curseur change aussitôt la souris (bureau, applis GTK) ; il est encore là après une reconnexion. Pareil pour la taille.
- [ ] Icônes et curseur : choisir un autre thème d'icônes change le dock, le lanceur et Fichiers sans rien relancer.
- [ ] Logiciels par défaut : changer le navigateur, puis `Ctrl+↵` dans le lanceur ouvre le nouveau ; `xdg-settings get default-web-browser` le confirme. Le choix est encore là en rouvrant la page.
- [ ] Logiciels par défaut : changer le terminal, puis `> htop` dans le lanceur s'ouvre dedans ; `Super+T` aussi, une fois relié (`docs/hyprland.md`).
- [ ] Raccourcis : « Ouvrir le fichier » ouvre `hyprland.lua`.
- [ ] Raccourcis : les touches affichées sont celles de `hyprland.lua`. En changer une, « Actualiser » : la page et le raccourci suivent.
- [ ] Après un redémarrage de la session, tous ces réglages sont gardés.

- [ ] Page Langue : « Celle du système » au départ, le shell en français. English : tout change tout de suite (paramètres, pastille, calendrier, lanceur, `Super+V`) ; retour au français de même.
- [ ] Page Langue, Clavier : la liste défile et s'ouvre sur le choix du moment ; une autre disposition vaut tout de suite, sa variante aussi, encore après `hyprctl reload` et une reconnexion. « Celui de hyprland.lua » remet l'ancien.
- [ ] En anglais : une capture d'écran (notification et nom du fichier « Screenshot from … »), un émoji cherché en anglais, puis l'écran de connexion (après avoir relancé `greeter/installer.sh` une fois).

## 11. Écran de connexion
D'abord sans rien installer : `outils/essai-greeter.sh` (mot de passe `test`), puis `greeter/installer.sh`.
- [ ] La carte en haut au centre : session, date et heure, ⏻, photo, nom, mot de passe ; les deux menus s'ouvrent.
- [ ] Mauvais mot de passe : bord rouge, le champ tremble. Verr. Maj : flèche orange. L'œil montre le mot de passe.
- [ ] Bon mot de passe : la carte redevient pastille, fondu au noir, puis la session.
- [ ] Paramètres › Écran de connexion : changer la photo et la session par défaut, visibles à la connexion suivante ; « Retirer » met la photo à la corbeille.
- [ ] Écran de connexion : après `greeter/installer.sh`, il prend le curseur et la taille choisis dans les paramètres (aussi pour un thème de `~/.local/share/icons`).

## 12. Mochi (facultatif, `docs/mochi.md`)
- [ ] À la connexion il arrive seul, sans prendre le clavier ; il reste en place quand on change d'espace.
- [ ] Le glisser le déplace sans trembler ; clic droit : son menu s'ouvre à côté de lui.
- [ ] Ses bulles n'interrompent pas la frappe. Il n'est ni dans le dock, ni dans Alt+Tab ; sur un espace vide, le dock reste visible.
- [ ] Il réagit à la frappe, à un terminal, à Fichiers et à une vidéo YouTube ; il s'endort après 2 minutes sans rien toucher et se réveille au retour.
- [ ] Avec Mochi et ses bulles, sans rien toucher : l'écran se verrouille quand même, 2 minutes plus tard que réglé au plus.
- [ ] `Ctrl+Alt+E` ouvre ses émotes.

## À me signaler
Les messages `WARN` ou `ERROR` du terminal, et une capture de ce qui ne ressemble pas à la maquette.
