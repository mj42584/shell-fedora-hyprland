# Checklist de test sur le PC

Avant de commencer : appliquer [niri.md](niri.md), puis lancer le shell à la main dans un terminal
pour voir les messages : `qs -c shell-fedora-niri` (Ctrl+C pour l'arrêter).
Le shell se recharge tout seul quand un fichier `.qml` change.

**Sécurité verrouillage.** Si le shell plante pendant que l'écran est verrouillé, Niri garde l'écran noir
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
- [ ] Bordure de la fenêtre active à la couleur de l'accent (voir niri.md, include).

## 2. Centre de contrôle (clic sur la pilule)
- [ ] Clic : il s'ouvre ; le survol seul n'ouvre rien.
- [ ] Un second clic sur la pilule, Échap ou un clic à côté le ferme.
- [ ] Batterie à gauche ; Capture, Paramètres, Verrouiller, Éteindre à droite.
- [ ] Curseur de volume (et muet) ; flèche → sous-page Sortie son : changer de sortie marche.
- [ ] Curseur du micro visible seulement quand une appli l'utilise.
- [ ] Curseur de luminosité (portable uniquement).
- [ ] 7 tuiles : Wi-Fi, Bluetooth, Énergie (sous-titre Performance / Équilibré / Économie), Éclairage nocturne, Style sombre, Ne pas déranger, Mode avion.
- [ ] Flèche de Wi-Fi, Bluetooth, Énergie, bouton Éteindre : sous-page qui glisse et remplace le panneau (même hauteur) ;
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
- [ ] Elle montre l'heure, le témoin, le point (ou la cloche) ; sa largeur s'adapte.
- [ ] Clic gauche : elle s'étire en panneau (ressort), l'heure reste en haut ; onglet Notifications s'il y a des non lues, sinon Réglages.
- [ ] Onglets au clic ou avec ← → ; le contenu glisse et la hauteur suit ; sous-pages aussi dans Réglages ; Échap.
- [ ] `Super+Z` : la barre (ou la pastille) part et les fenêtres montent ; souris au bord haut : elle revient et repousse les fenêtres,
      puis repart 400 ms après la sortie ; bulles et OSD toujours visibles ; second `Super+Z` : retour normal.

## 6. Finitions
- [ ] Verrouillage : bouton Verrouiller, puis mot de passe faux (message rouge) puis juste.
- [ ] Après 5 min sans rien toucher, l'écran se verrouille (swayidle).
- [ ] `pkexec true` : dialogue « Authentification requise », Détails, Annuler / Authentifier.
- [ ] Témoins : orange près de l'heure pendant un appel micro, la caméra, un partage d'écran.
- [ ] Deux écrans : une barre chacun ; bulles, OSD et lanceur sur l'écran qui a le focus.
- [ ] Fond d'écran : au démarrage la lune (ou le fond choisi) apparaît en fondu, swaybg n'est plus lancé ;
      dans le lanceur, « fond d'écran » ou « wallpaper » : rubrique Wallpaper sous Fichiers, tout `~/Pictures/Wallpapers` avec miniatures ;
      survol ou flèches ; en pied « Ctrl+W Définir comme fond d'écran » ; Ctrl+W change le fond en fondu, le lanceur reste ouvert,
      puis l'accent suit (matugen) ; ↵ ouvre l'image ; le fond suit au verrouillage et dans la vue d'ensemble de Niri.
- [ ] matugen : générer `couleurs.json` (voir `matugen/README.md`) ; l'accent et les fonds suivent.

## À me signaler
Les messages `WARN` ou `ERROR` du terminal, et une capture de ce qui ne ressemble pas à la maquette.
