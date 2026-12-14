# Checklist de test sur le PC

Avant de commencer : appliquer [niri.md](niri.md), puis lancer le shell à la main dans un terminal
pour voir les messages : `qs -c shell-fedora-niri` (Ctrl+C pour l'arrêter).
Le shell se recharge tout seul quand un fichier `.qml` change.

**Sécurité verrouillage.** Si le shell plante pendant que l'écran est verrouillé, Niri garde l'écran noir
(c'est voulu). Passer sur un TTY (Ctrl+Alt+F3), puis :
`WAYLAND_DISPLAY=wayland-1 qs -c shell-fedora-niri -d` et `WAYLAND_DISPLAY=wayland-1 qs -c shell-fedora-niri ipc call verrou verrouiller`,
revenir sur la session (Ctrl+Alt+F2 en général) et taper le mot de passe.

## 1. Barre complète
- [ ] Barre de 32 px en haut de chaque écran ; les fenêtres commencent dessous.
- [ ] Points des espaces de travail à gauche : l'actif s'étire en pilule ; un clic change d'espace.
- [ ] Date et heure au centre, à l'heure, en français (« lun. 14 déc. 15:48 »).
- [ ] Pilule Wi-Fi / son / batterie à droite, avec le pourcentage juste.

## 2. Centre de contrôle (clic sur la pilule)
- [ ] S'ouvre en haut à droite sur l'écran cliqué ; Échap ou un clic à côté le ferme.
- [ ] Batterie à gauche ; Capture, Paramètres, Verrouiller, Éteindre à droite.
- [ ] Curseur de volume (et muet), menu Sortie son : changer de sortie marche.
- [ ] Curseur du micro visible seulement quand une appli l'utilise.
- [ ] Curseur de luminosité (portable uniquement).
- [ ] Wi-Fi : bascule, menu des réseaux, connexion à un réseau connu.
- [ ] Bluetooth : bascule, menu des appareils, connexion du casque.
- [ ] Mode d'alimentation : menu Performance / Équilibré / Économie d'énergie.
- [ ] Éclairage nocturne (gammastep), Style sombre (fenêtres GTK sombres ↔ claires), Ne pas déranger, Mode avion.
- [ ] Barre → Pastille, puis retour ; le choix reste après `qs` relancé (`~/.config/shell-fedora-niri/config.json`).
- [ ] Menu Éteindre : Mettre en veille, Redémarrer…, Éteindre… (dialogue + compte à rebours, Annuler), Se déconnecter….
- [ ] Navigation au clavier (Tab) : anneau accent seulement au clavier, jamais au clic.

## 3. Notifications
- [ ] `notify-send "Test" "Bonjour"` : bulle en haut à droite 5 s, puis un point accent près de l'heure.
- [ ] Clic sur l'heure : non lues + calendrier ; le point s'éteint ; Tout effacer ; croix d'une notification.
- [ ] `notify-send -u critical "Urgent" "Reste affichée"` : bulle accent qui reste.
- [ ] Ne pas déranger : plus de bulle normale, l'urgente passe quand même.
- [ ] Batterie ≤ 5 % sur batterie : bulle « Batterie très faible » qui part au branchement du chargeur.

## 4. OSD et lanceur
- [ ] Touches volume : pilule en bas au centre, disparaît après 1,5 s ; muet affiche « Muet ».
- [ ] Touches luminosité : idem.
- [ ] `Super+D` : champ seul ; taper « fi » : Applications puis Fichiers ; ↑↓, Entrée, Échap.

## 5. Pastille
- [ ] Bascule animée barre → pastille ; les fenêtres suivent (écart constant).
- [ ] La pastille montre l'heure, le témoin, le point ; sa largeur s'adapte.
- [ ] Un clic la transforme en centre de contrôle (ressort) ; Échap la referme.

## 6. Finitions
- [ ] Verrouillage : bouton Verrouiller, puis mot de passe faux (message rouge) puis juste.
- [ ] Après 5 min sans rien toucher, l'écran se verrouille (swayidle).
- [ ] `pkexec true` : dialogue « Authentification requise », Détails, Annuler / Authentifier.
- [ ] Témoins : orange près de l'heure pendant un appel micro, la caméra, un partage d'écran.
- [ ] Deux écrans : une barre chacun ; bulles, OSD et lanceur sur l'écran qui a le focus.
- [ ] matugen : générer `couleurs.json` (voir `matugen/README.md`) ; l'accent et les fonds suivent.

## À me signaler
Les messages `WARN` ou `ERROR` du terminal, et une capture de ce qui ne ressemble pas à la maquette.
